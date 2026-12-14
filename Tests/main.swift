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
