// mouse move x y | mouse click x y | mouse drag x1 y1 x2 y2 secs | mouse glide x1 y1 x2 y2 secs | mouse trusted
import ApplicationServices
import Foundation
let a = CommandLine.arguments
func post(_ t: CGEventType, _ p: CGPoint, _ b: CGMouseButton = .left) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: b)!.post(tap: .cghidEventTap) }
func d(_ i: Int) -> Double { Double(a[i])! }
switch a[1] {
case "trusted": print(AXIsProcessTrusted())
case "move": post(.mouseMoved, CGPoint(x: d(2), y: d(3)))
case "click": let p = CGPoint(x: d(2), y: d(3)); post(.mouseMoved, p); usleep(80_000); post(.leftMouseDown, p); usleep(70_000); post(.leftMouseUp, p)
case "rclick": let p = CGPoint(x: d(2), y: d(3)); post(.mouseMoved, p); usleep(80_000); post(.rightMouseDown, p, .right); usleep(70_000); post(.rightMouseUp, p, .right)
case "glide", "drag":
    let p1 = CGPoint(x: d(2), y: d(3)), p2 = CGPoint(x: d(4), y: d(5)); let secs = d(6); let n = max(2, Int(secs * 60))
    let drag = a[1] == "drag"
    if drag { post(.leftMouseDown, p1); usleep(100_000) }
    for i in 0...n {
        let t = Double(i) / Double(n); let e = t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3) / 2
        let p = CGPoint(x: p1.x + (p2.x - p1.x) * e, y: p1.y + (p2.y - p1.y) * e)
        post(drag ? .leftMouseDragged : .mouseMoved, p); usleep(useconds_t(secs / Double(n) * 1_000_000))
    }
    if drag { usleep(80_000); post(.leftMouseUp, p2) }
case "hotkey": // ⌃⇧1
    for down in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: 18, keyDown: down)!; e.flags = [.maskControl, .maskShift]; e.post(tap: .cghidEventTap); usleep(40_000) }
default: break
}
