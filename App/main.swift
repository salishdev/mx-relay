import AppKit
import ServiceManagement

if CommandLine.arguments.contains("--test") {
    for (x,y,d) in [(-278,-44,"left"),(3,-303,"up"),(762,98,"right"),(45,231,"down")] {
        var s = Stroke()
        precondition(s.move(x,y,100) == d && s.move(x,y,100) == nil)
    }
    var s = Stroke()
    precondition(s.move(10,10,100) == nil && s.move(100,100,100) == nil)
    precondition(shouldFlip(false,0,0,false) && !shouldFlip(true,0,0,false))
    precondition(shouldFlip(true,0,0,true) && !shouldFlip(true,1,0,true) && !shouldFlip(false,0,1,true))
    precondition(binding("up",["32":["enabled":true,"value":["parameters":[65535,126,9961472]]]]) == original)
    print("Gesture, scroll filter and binding checks passed")
    exit(0)
}
defaults.register(defaults:["automatic":true,"gestures":true,"freeze":true,"reverse":true,"threshold":100,
                            "left":"right","right":"left","up":"up","down":"down"])
class Relay: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let menu = NSMenu()
    func applicationDidFinishLaunching(_ note: Notification) {
        item.button?.title = "MX"
        item.button?.toolTip = "MX Relay"
        menu.delegate = self
        item.menu = menu
        monitorRouting()
        install()
        if tap == nil {
            let alert = NSAlert()
            alert.messageText = "Allow MX Relay to control your Mac"
            alert.informativeText = "Enable MX Relay in Accessibility, then quit and reopen it. If needed, allow Input Monitoring too."
            alert.addButton(withTitle:"Open Accessibility")
            alert.addButton(withTitle:"Later")
            NSApp.activate(ignoringOtherApps:true)
            if alert.runModal() == .alertFirstButtonReturn { settings() }
        }
    }
    func settings() {
        NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @discardableResult func add(_ m:NSMenu,_ title:String,_ key:String = "",_ checked:Bool = false) -> NSMenuItem {
        let entry = NSMenuItem(title:title,action:key.isEmpty ? nil : #selector(selectItem(_:)),keyEquivalent:"")
        entry.target = self; entry.representedObject = key
        entry.state = checked ? .on : .off
        m.addItem(entry)
        return entry
    }
    func menuNeedsUpdate(_ m:NSMenu) {
        m.removeAllItems()
        add(m,"MX Relay · " + (tap == nil ? "Permission needed" : defaults.bool(forKey:"paused") ? "Paused":"Active"))
        if tap == nil { add(m,"Open Accessibility…","access"); add(m,"Retry Connection","retry") }
        let auto = defaults.bool(forKey:"automatic")
        add(m,"Automatic Handoff","automatic",auto)
        if auto {
            add(m,routing.mouse.rawValue)
            add(m,routing.mouse == .absent ? "Receiving · Mouse filters enabled" : "Only identified Universal Control input")
        }
        add(m,"Pause MX Relay","paused",defaults.bool(forKey:"paused"))
        m.addItem(.separator())
        add(m,"Reverse Vertical Wheel","reverse",defaults.bool(forKey:"reverse"))
        add(m,"Include Smooth Wheels","smooth",defaults.bool(forKey:"smooth"))
        if lastPID >= 0 {
            let source = NSRunningApplication(processIdentifier:lastPID)?.localizedName ?? "PID \(lastPID)"
            add(m,"\(lastWheel) · \(source)")
        } else { add(m,lastWheel) }
        m.addItem(.separator())
        let buttons = NSMenu()
        add(m,"Mouse Buttons").submenu = buttons
        if let lastButton { add(buttons,"Last button · \(lastButton)") }
        var numbers = Set(buttonNames.keys)
        if let lastButton { numbers.insert(lastButton) }
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("button") {
            if let number = Int64(key.dropFirst(6)), number >= 2 { numbers.insert(number) }
        }
        numbers.remove(swipeButton)
        for number in numbers.sorted() {
            let value = buttonAction(number)
            let sub = NSMenu()
            let name = buttonNames[number] ?? "Extra"
            let label = buttonLabels[buttonActions.firstIndex(of:value) ?? 0]
            add(buttons,"\(name) (\(number)) · \(label)").submenu = sub
            for (title,key) in zip(buttonLabels,buttonActions) {
                add(sub,title,"button\(number):\(key)",key == value)
            }
        }
        add(m,"Thumb Pad Gestures","gestures",defaults.bool(forKey:"gestures"))
        add(m,"Hold Pointer Still","freeze",defaults.bool(forKey:"freeze"))
        let sensitivity = NSMenu()
        add(m,"Gesture Threshold").submenu = sensitivity
        for t in [35,60,100,150,220] {
            add(sensitivity,"\(t) counts","threshold:\(t)",defaults.integer(forKey:"threshold") == t)
        }
        for (i,dir) in directions.enumerated() {
            let value = defaults.string(forKey:dir) ?? "off"
            let sub = NSMenu()
            let arrow = ["←","→","↑","↓"][i]
            add(m,"\(arrow)   \(labels[actions.firstIndex(of:value) ?? 4])").submenu = sub
            for (label,key) in zip(labels,actions) { add(sub,label,"\(dir):\(key)",key == value) }
        }
        m.addItem(.separator())
        add(m,"Launch at Login","login",SMAppService.mainApp.status == .enabled)
        add(m,"Quit MX Relay","quit").keyEquivalent = "q"
    }
    @objc func selectItem(_ sender:NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        stroke = nil
        switch key {
        case "access": settings()
        case "retry": install()
        case "quit": NSApp.terminate(nil)
        case "login":
            do {
                let service = SMAppService.mainApp
                if service.status == .enabled { try service.unregister() }
                else if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } catch { NSAlert(error:error).runModal() }
        default:
            let parts = key.components(separatedBy:":")
            if parts.count == 2 { defaults.set(parts[1],forKey:parts[0]) }
            else { defaults.set(!defaults.bool(forKey:key),forKey:key) }
        }
    }
}
let app = NSApplication.shared
let relay = Relay()
app.delegate = relay
app.run()
