// Select the next or previous tab in the focused Claude tab strip (e.g. Files / Terminal / Changes),
// wrapping around at either end. Claude has no shortcut for this.
// The tab strip is the one that holds keyboard focus, or the only strip with more than one tab
// when focus is elsewhere.
// Usage: claude-switch-tab next|previous [--dry-run]
// Pass --dry-run to print the tab that would be selected instead of selecting it.
// Failures are appended to ~/Library/Logs/claude-switch-tab.log.
import AppKit
import ApplicationServices

let isDryRun = CommandLine.arguments.contains("--dry-run")
let logPath = NSString(string: "~/Library/Logs/claude-switch-tab.log").expandingTildeInPath

enum Direction: String {
    case next
    case previous
}

guard let direction = CommandLine.arguments.dropFirst().compactMap(Direction.init(rawValue:)).first else {
    fail("usage: claude-switch-tab next|previous [--dry-run]")
}
guard AXIsProcessTrusted() else { fail("not trusted for Accessibility") }
guard let claude = NSRunningApplication.runningApplications(withBundleIdentifier: "com.anthropic.claudefordesktop").first else {
    fail("Claude is not running")
}

let application = AXUIElementCreateApplication(claude.processIdentifier)
// Electron only builds its accessibility tree once asked to.
AXUIElementSetAttributeValue(application, "AXManualAccessibility" as CFString, kCFBooleanTrue)

guard let window = attribute(application, kAXFocusedWindowAttribute) as! AXUIElement? else { fail("no focused window") }

let tabStrips = findTabStrips(in: window)
let focusedElement = attribute(application, kAXFocusedUIElementAttribute) as! AXUIElement?
let focusedStrip = focusedElement.flatMap { focused in tabStrips.first { contains($0.strip, focused) } }
let multiTabStrips = tabStrips.filter { $0.tabs.count > 1 }
guard let targetStrip = focusedStrip ?? (multiTabStrips.count == 1 ? multiTabStrips.first : nil) else {
    fail("could not tell which tab strip to use (\(multiTabStrips.count) strips have more than one tab)")
}
guard let activeTabIndex = targetStrip.tabs.firstIndex(where: isSelectedTab) else { fail("no selected tab in the strip") }

let tabCount = targetStrip.tabs.count
let step = direction == .next ? 1 : -1
let targetTab = targetStrip.tabs[(activeTabIndex + step + tabCount) % tabCount]

if isDryRun {
    print("Would select \"\(label(of: targetTab))\"")
} else {
    AXUIElementPerformAction(targetTab, kAXPressAction as CFString)
}

func fail(_ message: String) -> Never {
    let line = "\(Date()) claude-switch-tab: \(message)\n"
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

// A tab strip is the parent of a set of tabs; group the window's tabs by it.
func findTabStrips(in window: AXUIElement) -> [(strip: AXUIElement, tabs: [AXUIElement])] {
    var tabStrips: [(strip: AXUIElement, tabs: [AXUIElement])] = []
    for tab in findAll(in: window, where: isTab) {
        guard let strip = attribute(tab, kAXParentAttribute) as! AXUIElement? else { continue }
        if let index = tabStrips.firstIndex(where: { CFEqual($0.strip, strip) }) {
            tabStrips[index].tabs.append(tab)
        } else {
            tabStrips.append((strip, [tab]))
        }
    }
    return tabStrips
}

func findAll(in element: AXUIElement, where matches: (AXUIElement) -> Bool) -> [AXUIElement] {
    (matches(element) ? [element] : []) + children(of: element).flatMap { findAll(in: $0, where: matches) }
}

func isTab(_ element: AXUIElement) -> Bool {
    attribute(element, kAXSubroleAttribute) as? String == "AXTabButton"
}

func isSelectedTab(_ element: AXUIElement) -> Bool {
    if let selected = attribute(element, kAXSelectedAttribute) as? Bool, selected { return true }
    return (attribute(element, kAXValueAttribute) as? NSNumber)?.boolValue ?? false
}

func contains(_ ancestor: AXUIElement, _ element: AXUIElement) -> Bool {
    var current: AXUIElement? = element
    while let node = current {
        if CFEqual(node, ancestor) { return true }
        current = attribute(node, kAXParentAttribute) as! AXUIElement?
    }
    return false
}

func children(of element: AXUIElement) -> [AXUIElement] {
    attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
}

// Web content puts an element's text in its title or its description, depending on the role.
func label(of element: AXUIElement) -> String {
    let title = attribute(element, kAXTitleAttribute) as? String ?? ""
    let description = attribute(element, kAXDescriptionAttribute) as? String ?? ""
    return (title.isEmpty ? description : title).trimmingCharacters(in: .whitespacesAndNewlines)
}

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}
