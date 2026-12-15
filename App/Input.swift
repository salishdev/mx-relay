import AppKit

let directions = ["left","right","up","down"]
let actions = ["right","left","up","down","off"]
let labels = ["Next Space","Previous Space","Mission Control","Application Windows","Do Nothing"]
let defaults = UserDefaults.standard
// Native numbers on the receiving Mac once Options+ releases the MX Master 4.
let buttonNames: [Int64:String] = [2:"Wheel Click", 3:"Back", 4:"Forward", 5:"Gesture Button", 6:"Thumb Pad"]
// Swipes run on the thumb pad and it gets no button action.
let swipeButton: Int64 = 6
let buttonActions = ["pass","back","forward","middle","lookup"] + actions
let buttonLabels = ["Pass Through","Back","Forward","Middle Click","Look Up"] + labels
func buttonAction(_ number: Int64) -> String {
    let fallback = [3:"back", 4:"forward", 5:"lookup"][number] ?? "pass"
    guard let action = defaults.string(forKey:"button\(number)"),
          buttonActions.contains(action) else { return fallback }
    return action
}
var lastButton: Int64?
// Keep drag and release paired with the original press across settings changes.
private var heldButtons = [Int64:String]()
func handleButton(_ type: CGEventType, _ event: CGEvent, _ number: Int64,
                  allowed: Bool, perform: (String) -> Void) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    if type == .otherMouseDown {
        heldButtons[number] = allowed ? buttonAction(number) : nil
    }
    guard let action = heldButtons[number] else { return pass }
    if type == .otherMouseUp { heldButtons[number] = nil }
    switch action {
    case "pass": return pass
    case "middle":
        event.setIntegerValueField(.mouseEventButtonNumber,value:2)
        return pass
    case "off": return nil
    default:
        if type == .otherMouseDown { perform(action) }
        return nil
    }
}

struct Stroke {
    var anchor: CGPoint?
    var suppressedMotion = false
    var x = 0, y = 0
    var fired = false
    mutating func move(_ dx:Int, _ dy:Int, _ threshold:Int) -> String? {
        x += dx; y += dy
        guard !fired, max(abs(x),abs(y)) >= threshold,
              max(abs(x),abs(y))*4 >= min(abs(x),abs(y))*5 else { return nil }
        fired = true
        if abs(x) > abs(y) { return x < 0 ? "left":"right" }
        return y < 0 ? "up":"down"
    }
}
func shouldFlip(_ continuous:Bool, _ phase:Int64, _ momentum:Int64, _ smooth:Bool) -> Bool {
    phase == 0 && momentum == 0 && (!continuous || smooth)
}
let vertical: [CGEventField] = [.scrollWheelEventDeltaAxis1,.scrollWheelEventPointDeltaAxis1,.scrollWheelEventFixedPtDeltaAxis1]
func flip(_ e:CGEvent) {
    let values = vertical.map { e.getIntegerValueField($0) }
    for (field,value) in zip(vertical,values) { e.setIntegerValueField(field,value: -value) }
}
var tap: CFMachPort?
var stroke: Stroke?
var started: UInt64 = 0
var lastWheel = "No vertical scroll detected"
var lastPID: Int32 = -1
func handle(_ type:CGEventType,_ e:CGEvent,
            perform: (String) -> Void = { key in DispatchQueue.main.async { post(key) } },
            restore: (CGPoint) -> CGError = CGWarpMouseCursorPosition) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(e)
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        stroke = nil
        heldButtons.removeAll()
        if let tap { CGEvent.tapEnable(tap:tap,enable:true) }
        return pass
    }
    let paused = defaults.bool(forKey:"paused")
    let pid = Int32(truncatingIfNeeded:e.getIntegerValueField(.eventSourceUnixProcessID))
    let allowed = !paused && routing.accepts(pid,automatic:defaults.bool(forKey:"automatic"))
    if paused { stroke = nil }
    let number = e.getIntegerValueField(.mouseEventButtonNumber)
    if type == .otherMouseDown && number >= 2 { lastButton = number }
    if number >= 2 && number != swipeButton && (type == .otherMouseDown || type == .otherMouseDragged || type == .otherMouseUp) {
        return handleButton(type,e,number,allowed:allowed,perform:perform)
    }
    if paused { return pass }
    if type == .scrollWheel {
        guard vertical.contains(where:{ e.getIntegerValueField($0) != 0 }) else { return pass }
        let continuous = e.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        let phase = e.getIntegerValueField(.scrollWheelEventScrollPhase)
        let momentum = e.getIntegerValueField(.scrollWheelEventMomentumPhase)
        let reverse = allowed && defaults.bool(forKey:"reverse") && shouldFlip(continuous,phase,momentum,defaults.bool(forKey:"smooth"))
        lastPID = pid
        let kind = phase != 0 || momentum != 0 ? "Phased" : continuous ? "Smooth" : "Discrete"
        lastWheel = "\(kind) · \(reverse ? "reversed":"unchanged")"
        if reverse { flip(e) }
        return pass
    }
    guard allowed else { stroke = nil; return pass }
    guard defaults.bool(forKey:"gestures") else { return pass }
    let matches = number == swipeButton
    if stroke != nil && e.timestamp &- started > 4_000_000_000 { stroke = nil }
    if type == .otherMouseDown && matches {
        stroke = Stroke(anchor: defaults.bool(forKey:"freeze") ? e.location : nil)
        started = e.timestamp
        return nil
    }
    guard stroke != nil else { return pass }
    if type == .otherMouseUp && matches {
        let finished = stroke
        stroke = nil
        // Dropping drag events hides the motion but can leave Quartz's
        // absolute position at the end of the drag. Reset before the next move.
        if let finished, finished.suppressedMotion, let anchor = finished.anchor {
            if restore(anchor) != .success { NSLog("Could not restore gesture position") }
        }
        return nil
    }
    if type == .mouseMoved || (type == .otherMouseDragged && matches) {
        let dx = Int(e.getIntegerValueField(.mouseEventDeltaX))
        let dy = Int(e.getIntegerValueField(.mouseEventDeltaY))
        if let dir = stroke?.move(dx,dy,defaults.integer(forKey:"threshold")),
           let key = defaults.string(forKey:dir), directions.contains(key) {
            perform(key)
        }
        if stroke?.anchor != nil {
            stroke?.suppressedMotion = true
            return nil
        }
    }
    return pass
}
func install() {
    guard tap == nil else { return }
    let types: [CGEventType] = [.otherMouseDown,.otherMouseUp,.otherMouseDragged,.mouseMoved,.scrollWheel]
    let mask = types.reduce(UInt64(0)) { $0 | (1 << $1.rawValue) }
    tap = CGEvent.tapCreate(tap:.cghidEventTap,place:.headInsertEventTap,options:.defaultTap,
        eventsOfInterest:mask,callback:{ _,t,e,_ in handle(t,e) },userInfo:nil)
    if let tap {
        CFRunLoopAddSource(CFRunLoopGetMain(),CFMachPortCreateRunLoopSource(nil,tap,0),.commonModes)
        CGEvent.tapEnable(tap:tap,enable:true)
    }
}
