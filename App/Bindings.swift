import AppKit
let codes: [String:CGKeyCode] = ["left":123,"right":124,"down":125,"up":126]
let ids = ["up":"32","down":"33","left":"79","right":"81"]
let prefs = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString,
    "com.apple.symbolichotkeys" as CFString) as? [String:Any] ?? [:]
let original: CGEventFlags = [.maskAlternate,.maskCommand,.maskSecondaryFn]
func binding(_ name: String, _ table: [String:Any]) -> CGEventFlags? {
    guard let id = ids[name], let code = codes[name] else { return nil }
    guard let item = table[id] as? [String:Any] else {
        print("\(name): no saved binding, assuming Control-arrow")
        return [.maskControl,.maskSecondaryFn]
    }
    guard item["enabled"] as? Bool == true, let value = item["value"] as? [String:Any],
          let p = value["parameters"] as? [Int], p.count == 3, p[1] == Int(code),
          p[2] >= 0 else { return nil }
    return CGEventFlags(rawValue:UInt64(p[2]))
}
func shortcut(_ name: String) -> (CGKeyCode, CGEventFlags)? {
    if name == "lookup" { return (2, [.maskControl,.maskCommand]) } // Control-Command-D
    // Command-[ and Command-] in browsers and Finder.
    if name == "back" { return (33, .maskCommand) }
    if name == "forward" { return (30, .maskCommand) }
    guard let key = codes[name], let flags = binding(name,prefs) else { return nil }
    return (key, flags)
}
func post(_ name: String) {
    guard let (key, flags) = shortcut(name) else { print("Skipped \(name)"); return }
    guard let src = CGEventSource(stateID:.hidSystemState),
          let down = CGEvent(keyboardEventSource:src,virtualKey:key,keyDown:true),
          let up = CGEvent(keyboardEventSource:src,virtualKey:key,keyDown:false)
    else { print("Could not create shortcut"); return }
    down.flags = flags
    up.flags = flags
    down.post(tap:.cghidEventTap)
    DispatchQueue.main.asyncAfter(deadline:.now()+0.04) {
        up.post(tap:.cghidEventTap)
        print("Posted \(name) flags=0x\(String(flags.rawValue,radix:16))")
    }
}
