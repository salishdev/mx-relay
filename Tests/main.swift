import AppKit
for units in [CGScrollEventUnit.pixel,.line] {
    for amount: Int32 in [-9,3] {
        let e = CGEvent(scrollWheelEvent2Source:nil,units:units,wheelCount:2,wheel1:amount,wheel2:4,wheel3:0)!
        let horizontal: [CGEventField] = [.scrollWheelEventDeltaAxis2,.scrollWheelEventPointDeltaAxis2,.scrollWheelEventFixedPtDeltaAxis2]
        let v = vertical.map { e.getIntegerValueField($0) }
        let h = horizontal.map { e.getIntegerValueField($0) }
        flip(e)
        precondition(vertical.map { e.getIntegerValueField($0) } == v.map { -$0 })
        precondition(horizontal.map { e.getIntegerValueField($0) } == h)
    }
}
print("4 scroll events passed, including horizontal preservation")
for transport in ["USB","Bluetooth","Bluetooth Low Energy","Virtual","SPI"] {
    let mouse: [String:Any] = ["PrimaryUsagePage":1,"PrimaryUsage":2,"Transport":transport]
    precondition(isLocalMouse(mouse) == (transport == "USB" || transport.hasPrefix("Bluetooth")))
}
precondition(!isLocalMouse(["Transport":"USB","PrimaryUsagePage":1,"PrimaryUsage":6]))
var route = Routing(mouse:.local,universalPIDs:[123])
for state in [MouseState.local,.absent,.unknown,.local] {
    route.mouse = state
    precondition(route.accepts(123,automatic:true))
    precondition(route.accepts(0,automatic:true) == (state == .absent))
    precondition(route.accepts(0,automatic:false))
}
print("Routing checks passed. Current host: \(detectMouse().rawValue)")
// Exercise the event handler itself without posting any input.
defaults.register(defaults:["automatic":true,"paused":false,"reverse":true,"smooth":true])
let wheel = CGEvent(scrollWheelEvent2Source:nil,units:.line,wheelCount:1,wheel1:5,wheel2:0,wheel3:0)!
let before = wheel.getIntegerValueField(.scrollWheelEventDeltaAxis1)
for state in [MouseState.local,.unknown,.absent] {
    routing.mouse = state
    _ = handle(.scrollWheel,wheel)
    precondition(wheel.getIntegerValueField(.scrollWheelEventDeltaAxis1) == (state == .absent ? -before : before))
}
print("Local pass-through and incoming wheel checks passed")

// Feed Quartz events directly to the tap handler. Never move the real pointer.
func checkPointer(freeze: Bool, drag: Bool, expired: Bool = false) {
    defaults.register(defaults:["gestures":true,"freeze":freeze,"threshold":100,"right":"off"])
    let origin = CGPoint(x:-1240,y:330)
    var restored = [CGPoint]()
    func send(_ type: CGEventType, _ time: UInt64) -> Bool {
        let event = CGEvent(source:nil)!
        event.type = type
        event.timestamp = time
        event.location = type == .otherMouseDown ? origin : CGPoint(x:-940,y:340)
        event.setIntegerValueField(.mouseEventButtonNumber,value:6)
        event.setIntegerValueField(.mouseEventDeltaX,value:300)
        return handle(type,event,restore:{ restored.append($0); return .success }) == nil
    }
    precondition(send(.otherMouseDown,1))
    if drag { precondition(send(.otherMouseDragged,2) == freeze) }
    precondition(restored.isEmpty)
    precondition(send(.otherMouseUp,expired ? 5_000_000_000 : 3) == !expired)
    precondition(!send(.mouseMoved,6_000_000_000))
    precondition(restored == (freeze && drag && !expired ? [origin] : []))
}
checkPointer(freeze:true,drag:true)
checkPointer(freeze:false,drag:true)
checkPointer(freeze:true,drag:false)
checkPointer(freeze:true,drag:true,expired:true)
print("Pointer restore, pass-through, click and timeout checks passed")

defaults.register(defaults:["gestures":false])
var performed = [String]()
func button(_ number:Int64, _ type:CGEventType) -> Int64? {
    let event = CGEvent(source:nil)!
    event.type = type
    event.setIntegerValueField(.mouseEventButtonNumber,value:number)
    guard handle(type,event,perform:{ performed.append($0) }) != nil else { return nil }
    return event.getIntegerValueField(.mouseEventButtonNumber)
}
let sequence: [CGEventType] = [.otherMouseDown,.otherMouseDragged,.otherMouseUp]
for number: Int64 in [3,4,5] {
    for type in sequence { precondition(button(number,type) == nil) }
}
precondition(performed == ["back","forward","lookup"])
for (name,code) in [("back",33),("forward",30)] {
    let shortcutKey = shortcut(name)!
    precondition(shortcutKey.0 == code && shortcutKey.1 == .maskCommand)
}
let lookup = shortcut("lookup")!
precondition(lookup.0 == 2 && lookup.1 == [.maskControl,.maskCommand])
for number: Int64 in [2,7] {
    for type in sequence { precondition(button(number,type) == number) }
}
precondition(lastButton == 7)
defaults.register(defaults:["button5":"middle","button2":"up","button7":"off"])
precondition(button(5,.otherMouseDown) == 2)
defaults.register(defaults:["paused":true])
precondition(button(5,.otherMouseDragged) == 2 && button(5,.otherMouseUp) == 2)
for type in sequence { precondition(button(3,type) == 3) }
defaults.register(defaults:["paused":false])
routing.mouse = .local
for type in sequence { precondition(button(4,type) == 4) }
routing.mouse = .absent
for type in sequence {
    precondition(button(2,type) == nil)
    precondition(button(7,type) == nil)
}
precondition(performed == ["back","forward","lookup","up"])
// The thumb pad (6) runs swipes only: a saved action for it is ignored.
defaults.register(defaults:["button6":"lookup"])
for type in sequence { precondition(button(6,type) == 6) }
precondition(performed == ["back","forward","lookup","up"])
print("Navigation, middle click, extra button, pause and routing checks passed")
