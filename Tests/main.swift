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
