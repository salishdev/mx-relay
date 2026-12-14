import AppKit
import IOKit

enum MouseState: String {
    case local = "Local mouse connected"
    case absent = "No local mouse detected"
    case unknown = "Mouse detection unavailable"
}

func isLocalMouse(_ properties: [String:Any]) -> Bool {
    guard properties["PrimaryUsagePage"] as? Int == 1,
          properties["PrimaryUsage"] as? Int == 2 else { return false }
    let transport = (properties["Transport"] as? String ?? "").lowercased()
    return transport == "usb" || transport.hasPrefix("bluetooth")
}

// Read the registry without opening devices or requesting raw input access.
func detectMouse() -> MouseState {
    var iterator: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDDevice"), &iterator) == KERN_SUCCESS else { return .unknown }
    defer { IOObjectRelease(iterator) }
    var foundDevice = false
    while true {
        let device = IOIteratorNext(iterator)
        if device == 0 { break }
        defer { IOObjectRelease(device) }
        foundDevice = true
        var props = [String:Any]()
        for key in ["PrimaryUsagePage","PrimaryUsage","Transport"] {
            props[key] = IORegistryEntryCreateCFProperty(device,key as CFString,kCFAllocatorDefault,0)?.takeRetainedValue()
        }
        if isLocalMouse(props) { return .local }
    }
    return foundDevice && IOIteratorIsValid(iterator) != 0 ? .absent : .unknown
}

struct Routing {
    var mouse: MouseState = .unknown
    var universalPIDs = Set<Int32>()
    func accepts(_ pid: Int32, automatic: Bool) -> Bool {
        if !automatic || universalPIDs.contains(pid) { return true }
        // Quartz can deliver forwarded input without an identifiable source.
        return mouse == .absent
    }
}
var routing = Routing()
var routingTimer: Timer?
func refreshRouting() {
    let state = detectMouse()
    if state != routing.mouse { stroke = nil }
    routing.mouse = state
    routing.universalPIDs = Set(NSRunningApplication.runningApplications(
        withBundleIdentifier:"com.apple.universalcontrol").map { $0.processIdentifier })
}
func monitorRouting() {
    refreshRouting()
    routingTimer = Timer.scheduledTimer(withTimeInterval:1, repeats:true) { _ in refreshRouting() }
}
