// Press an item in the active Claude tab's right-click menu, e.g. "Close tab" or "Close other tabs"
// (Claude has no shortcuts for them).
// The active tab is the selected tab (aria-selected) in the strip that holds keyboard focus,
// or the only strip with more than one tab when focus is elsewhere.
// Usage: claude-tab-menu "<menu item>" [--dry-run]
// Pass --dry-run to open the menu and print what would be pressed, then dismiss it.
// Pass --dump to print the window's tabs instead.
// Failures are appended to ~/Library/Logs/claude-tab-menu.log.
import AppKit
import ApplicationServices

let isDryRun = CommandLine.arguments.contains("--dry-run")
let isDump = CommandLine.arguments.contains("--dump")
let menuItemLabel = CommandLine.arguments.dropFirst().first { !$0.hasPrefix("--") }?.lowercased()
let logPath = NSString(string: "~/Library/Logs/claude-tab-menu.log").expandingTildeInPath

func fail(_ message: String) -> Never {
    let line = "\(Date()) claude-tab-menu: \(message)\n"
    FileHandle.standardError.write(Data(line.utf8))
    if let logFile = FileHandle(forWritingAtPath: logPath) ?? {
        FileManager.default.createFile(atPath: logPath, contents: nil)
        return FileHandle(forWritingAtPath: logPath)
    }() {
        logFile.seekToEndOfFile()
        logFile.write(Data(line.utf8))
        logFile.closeFile()
    }
    NSSound.beep()
    exit(1)
}

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}

func children(of element: AXUIElement) -> [AXUIElement] {
    attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
}

func role(of element: AXUIElement) -> String? {
    attribute(element, kAXRoleAttribute) as? String
}

func subrole(of element: AXUIElement) -> String? {
    attribute(element, kAXSubroleAttribute) as? String
}

// Web content puts an element's text in its title or its description, depending on the role.
func label(of element: AXUIElement) -> String {
    let title = attribute(element, kAXTitleAttribute) as? String ?? ""
    let description = attribute(element, kAXDescriptionAttribute) as? String ?? ""
    return (title.isEmpty ? description : title).trimmingCharacters(in: .whitespacesAndNewlines)
}

func isTab(_ element: AXUIElement) -> Bool {
    subrole(of: element) == "AXTabButton"
}

func isSelectedTab(_ element: AXUIElement) -> Bool {
    if let selected = attribute(element, kAXSelectedAttribute) as? Bool, selected { return true }
    return (attribute(element, kAXValueAttribute) as? NSNumber)?.boolValue ?? false
}

func findAll(in element: AXUIElement, where matches: (AXUIElement) -> Bool) -> [AXUIElement] {
    (matches(element) ? [element] : []) + children(of: element).flatMap { findAll(in: $0, where: matches) }
}

func contains(_ ancestor: AXUIElement, _ element: AXUIElement) -> Bool {
    var current: AXUIElement? = element
    while let node = current {
        if CFEqual(node, ancestor) { return true }
        current = attribute(node, kAXParentAttribute) as! AXUIElement?
    }
    return false
}

guard AXIsProcessTrusted() else { fail("not trusted for Accessibility") }
guard let claude = NSRunningApplication.runningApplications(withBundleIdentifier: "com.anthropic.claudefordesktop").first else {
    fail("Claude is not running")
}

let application = AXUIElementCreateApplication(claude.processIdentifier)
// Electron only builds its accessibility tree once asked to.
AXUIElementSetAttributeValue(application, "AXManualAccessibility" as CFString, kCFBooleanTrue)

guard let window = attribute(application, kAXFocusedWindowAttribute) as! AXUIElement? else { fail("no focused window") }

// A tab strip is the parent of a set of tabs; group the window's tabs by it.
var tabStrips: [(strip: AXUIElement, tabs: [AXUIElement])] = []
for tab in findAll(in: window, where: isTab) {
    guard let strip = attribute(tab, kAXParentAttribute) as! AXUIElement? else { continue }
    if let index = tabStrips.firstIndex(where: { CFEqual($0.strip, strip) }) {
        tabStrips[index].tabs.append(tab)
    } else {
        tabStrips.append((strip, [tab]))
    }
}

if isDump {
    for (index, entry) in tabStrips.enumerated() {
        print("strip \(index): " + entry.tabs.map { (isSelectedTab($0) ? "*" : "") + label(of: $0) }.joined(separator: " | "))
    }
    exit(0)
}

guard let menuItemLabel else { fail("usage: claude-tab-menu \"<menu item>\" [--dry-run]") }

let focusedElement = attribute(application, kAXFocusedUIElementAttribute) as! AXUIElement?
let focusedStrip = focusedElement.flatMap { focused in tabStrips.first { contains($0.strip, focused) } }
let multiTabStrips = tabStrips.filter { $0.tabs.count > 1 }
guard let targetStrip = focusedStrip ?? (multiTabStrips.count == 1 ? multiTabStrips.first : nil) else {
    fail("could not tell which tab strip to use (\(multiTabStrips.count) strips have more than one tab)")
}
guard let activeTab = targetStrip.tabs.first(where: isSelectedTab) else { fail("no selected tab in the strip") }

AXUIElementPerformAction(activeTab, kAXShowMenuAction as CFString)

func findMenuItem() -> AXUIElement? {
    findAll(in: window, where: { role(of: $0) == "AXMenuItem" && label(of: $0).lowercased() == menuItemLabel }).first
}

var menuItem: AXUIElement?
for _ in 0..<20 where menuItem == nil {
    Thread.sleep(forTimeInterval: 0.05)
    menuItem = findMenuItem()
}
guard let menuItem else { fail("no \"\(menuItemLabel)\" item in the tab menu for \"\(label(of: activeTab))\"") }

let isEnabled = attribute(menuItem, kAXEnabledAttribute) as? Bool ?? true

if isDryRun || !isEnabled {
    print(isEnabled ? "Would press \"\(menuItemLabel)\" on \"\(label(of: activeTab))\"" : "\"\(menuItemLabel)\" is unavailable")
    // Dismiss the web menu with Escape.
    let escapeKeyCode: CGKeyCode = 53
    CGEvent(keyboardEventSource: nil, virtualKey: escapeKeyCode, keyDown: true)?.postToPid(claude.processIdentifier)
    CGEvent(keyboardEventSource: nil, virtualKey: escapeKeyCode, keyDown: false)?.postToPid(claude.processIdentifier)
} else {
    AXUIElementPerformAction(menuItem, kAXPressAction as CFString)
}
