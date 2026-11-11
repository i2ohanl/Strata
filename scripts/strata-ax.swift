import ApplicationServices
import Foundation
// usage: ax <pid> dump | ax <pid> press <title|description> [nth] | ax <pid> select <row text>
let a = CommandLine.arguments
guard AXIsProcessTrusted() else { print("NOT TRUSTED"); exit(2) }
let app = AXUIElementCreateApplication(pid_t(a[1])!)
func attr(_ e: AXUIElement, _ k: String) -> AnyObject? { var v: AnyObject?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
func label(_ e: AXUIElement) -> String { [kAXTitleAttribute, kAXDescriptionAttribute, kAXValueAttribute, kAXHelpAttribute].compactMap { attr(e, $0) as? String }.filter { !$0.isEmpty }.joined(separator: " | ") }
var found: [AXUIElement] = []
func walk(_ e: AXUIElement, _ depth: Int) {
    let role = attr(e, kAXRoleAttribute) as? String ?? "?"
    if a[2] == "dump" { print(String(repeating: "  ", count: depth) + role + " " + label(e)) }
    else if role != "AXStaticText", label(e).split(separator: "|").contains(where: { $0.trimmingCharacters(in: .whitespaces) == a[3] }) { found.append(e) }
    for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(c, depth + 1) }
}
walk(app, 0)
if a[2] == "select" {
    func row(of e: AXUIElement) -> AXUIElement? {
        var current: AXUIElement? = e
        while let c = current {
            if attr(c, kAXRoleAttribute) as? String == "AXRow" { return c }
            current = attr(c, kAXParentAttribute).map { $0 as! AXUIElement }
        }
        return nil
    }
    var texts: [AXUIElement] = []
    func collect(_ e: AXUIElement) {
        if attr(e, kAXRoleAttribute) as? String == "AXStaticText", label(e) == a[3] { texts.append(e) }
        for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { collect(c) }
    }
    collect(app)
    guard let text = texts.first, let r = row(of: text) else { print("row not found"); exit(1) }
    print("select:", AXUIElementSetAttributeValue(r, kAXSelectedAttribute as CFString, kCFBooleanTrue).rawValue)
}
if a[2] == "press" {
    let n = a.count > 4 ? Int(a[4])! : 0
    guard n < found.count else { print("not found (\(found.count) matches)"); exit(1) }
    print("press:", AXUIElementPerformAction(found[n], kAXPressAction as CFString).rawValue, "of", found.count)
}
