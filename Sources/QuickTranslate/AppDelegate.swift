import AppKit
import SwiftUI

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var translateService = TranslationService()
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = createStatusIcon()
            button.image?.isTemplate = false
            button.toolTip = "快捷翻译"
            button.action = #selector(togglePopoverFromMenu)
        }

        let contentView = TranslatePopoverView()
            .environmentObject(translateService)

        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 300)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)

        registerHotkey()
        checkAccessibilityPermission()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    @MainActor @objc func togglePopoverFromMenu() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            translateWithSelectedText { [weak self] text in
                guard let self = self, let text = text, !text.isEmpty else { return }
                self.translateService.sourceText = text
                self.translateService.translate()
                self.popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }

    // MARK: - Global Hotkey (Option+T)

    private func registerHotkey() {
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.option) && event.keyCode == 17 {
                self?.handleHotkey()
            }
        }
    }

    private func handleHotkey() {
        translateWithSelectedText { [weak self] text in
            guard let self = self, let text = text, !text.isEmpty else { return }

            Task { @MainActor in
                self.translateService.sourceText = text
                self.translateService.translate()

                let mouseLocation = NSEvent.mouseLocation
                let screenFrame = NSScreen.main?.frame ?? .zero

                let window = NSPanel(
                    contentRect: NSRect(x: mouseLocation.x + 10, y: mouseLocation.y - 20, width: 340, height: 260),
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered,
                    defer: false
                )
                window.isFloatingPanel = true
                window.level = .floating
                window.collectionBehavior = [.canJoinAllSpaces, .transient]
                window.isOpaque = false
                window.backgroundColor = .clear
                window.hasShadow = true
                window.animationBehavior = .utilityWindow

                if mouseLocation.x + 350 > screenFrame.maxX {
                    window.setFrameOrigin(NSPoint(x: mouseLocation.x - 350, y: mouseLocation.y - 20))
                }
                if mouseLocation.y - 280 < screenFrame.minY {
                    window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: mouseLocation.y + 30))
                }

                let hostingView = NSHostingView(rootView: TranslateBubbleView()
                    .environmentObject(self.translateService))
                hostingView.frame = NSRect(x: 0, y: 0, width: 340, height: 260)
                window.contentView = hostingView

                // Store reference to prevent deallocation
                objc_setAssociatedObject(self, "bubbleWindow", window, .OBJC_ASSOCIATION_RETAIN)

                // Close bubble when clicking outside or pressing Escape
                window.makeFirstResponder(hostingView)

                // Local monitor for Escape key
                NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                    if event.keyCode == 53,
                       let bubble = objc_getAssociatedObject(self, "bubbleWindow") as? NSWindow,
                       bubble.isVisible {
                        bubble.close()
                        objc_setAssociatedObject(self, "bubbleWindow", nil, .OBJC_ASSOCIATION_RETAIN)
                        return nil
                    }
                    return event
                }

                // Global monitor for clicks outside
                NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
                    if let bubble = objc_getAssociatedObject(self, "bubbleWindow") as? NSWindow,
                       bubble.isVisible,
                       event.windowNumber != bubble.windowNumber {
                        DispatchQueue.main.async {
                            bubble.close()
                            objc_setAssociatedObject(self, "bubbleWindow", nil, .OBJC_ASSOCIATION_RETAIN)
                        }
                    }
                }

                window.makeKeyAndOrderFront(nil)
            }
        }
    }

    private func translateWithSelectedText(completion: @escaping (String?) -> Void) {
        let source = CGEventSource(stateID: .combinedSessionState)

        let cmdDown = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: true)
        cmdDown?.flags = .maskCommand
        cmdDown?.post(tap: .cghidEventTap)

        let cDown = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: true)
        cDown?.flags = .maskCommand
        cDown?.post(tap: .cghidEventTap)

        let cUp = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: false)
        cUp?.flags = .maskCommand
        cUp?.post(tap: .cghidEventTap)

        let cmdUp = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: false)
        cmdUp?.post(tap: .cghidEventTap)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let text = NSPasteboard.general.string(forType: .string)
            completion(text)
        }
    }

    private func checkAccessibilityPermission() {
        if !AXIsProcessTrusted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                let alert = NSAlert()
                alert.messageText = "需要辅助功能权限"
                alert.informativeText = "快捷翻译需要辅助功能权限来监听全局快捷键和获取选中文本。请在系统设置 > 隐私与安全性 > 辅助功能中授权。"
                alert.alertStyle = .warning
                alert.addButton(withTitle: "打开系统设置")
                alert.addButton(withTitle: "稍后")
                if alert.runModal() == .alertFirstButtonReturn {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }
            }
        }
    }

    private func createStatusIcon() -> NSImage {
        let size: CGFloat = 18
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()

        let bubbleRect = NSRect(x: 1, y: 1, width: size - 2, height: size - 2)
        let bubble = NSBezierPath(roundedRect: bubbleRect, xRadius: 4, yRadius: 4)
        NSColor(calibratedRed: 100/255, green: 180/255, blue: 100/255, alpha: 1).set()
        bubble.lineWidth = 1.5
        bubble.stroke()

        let innerRect = NSRect(x: 3, y: 3, width: size - 6, height: size - 6)
        let inner = NSBezierPath(roundedRect: innerRect, xRadius: 3, yRadius: 3)
        NSColor(calibratedRed: 210/255, green: 240/255, blue: 210/255, alpha: 1).set()
        inner.fill()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .bold),
            .foregroundColor: NSColor(calibratedRed: 80/255, green: 160/255, blue: 80/255, alpha: 1)
        ]
        ("T" as NSString).draw(at: NSPoint(x: 5, y: 4), withAttributes: attrs)

        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}
