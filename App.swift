import AppKit
import SwiftUI

struct StateData: Codable {
    var plan = Plan()
    var run = Run.begin(Date(), Plan())
    var demo = true
    var hidden = false
    var pin = false
    var unitIndex = 0
}
final class Store: ObservableObject {
    private let preview: Bool
    @Published var data: StateData {
        didSet {
            if !preview, let raw = try? JSONEncoder().encode(data) {
                UserDefaults.standard.set(raw, forKey: "payData")
            }
        }
    }
    init(preview: Bool = false) {
        self.preview = preview
        if !preview, let raw = UserDefaults.standard.data(forKey: "payData"),
            var state = try? JSONDecoder().decode(StateData.self, from: raw)
        {
            state.plan.fixSchedule()
            data = state
        } else {
            data = StateData()
        }
    }
    func togglePin() {
        data.pin.toggle()
        AppHost.shared.layer()
    }
    func toggleRun() {
        let plan = data.plan
        let state = data.run.value(Date(), plan).state
        if state == "已暂停" || state == "计薪中" { data.run.toggle(Date(), plan) }
    }
}
final class Hosting: NSHostingView<Card> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
final class AppHost: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    static let shared = AppHost()
    let store = Store()
    var panel: NSPanel!
    var editor: NSWindow?
    var item: NSStatusItem!
    let menu = NSMenu()
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let main = NSMenu()
        let edit = NSMenu(title: "编辑")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = NSMenu(title: "秒薪")
        main.items[0].submenu?.addItem(
            withTitle: "退出秒薪", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        for (s, a, k) in [
            ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
        ] {
            edit.addItem(withTitle: s, action: NSSelectorFromString(a), keyEquivalent: k)
        }
        NSApp.mainMenu = main
        menu.delegate = self
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "yensign.circle", accessibilityDescription: "秒薪")
        item.button?.toolTip = "秒薪"
        item.menu = menu
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: cardW, height: cardH),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = "秒薪"
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        panel.contentView = Hosting(rootView: Card(store: store))
        if !panel.setFrameUsingName("SecondPayPanel")
            || !NSScreen.screens.contains(where: { $0.visibleFrame.contains(panel.frame) })
        {
            place()
        }
        panel.delegate = self
        layer()
        if !store.data.pin {
            // Briefly reveal the card over regular windows on launch.
            panel.level = .floating
            panel.orderFrontRegardless()
            DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
                if self?.panel.level == .floating { self?.layer() }
            }
        }
    }
    func windowDidMove(_ notification: Notification) { panel.saveFrame(usingName: "SecondPayPanel") }
    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if panel != nil && !NSScreen.screens.contains(where: { $0.visibleFrame.contains(panel.frame) }) {
            place()
        }
    }
    func place() {
        guard let r = NSScreen.main?.visibleFrame else { return }
        panel.setFrameOrigin(NSPoint(x: r.maxX - cardW - 26, y: r.maxY - cardH - 24))
    }
    func layer() {
        panel.level =
            store.data.pin
            ? .floating : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        panel.orderFrontRegardless()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        reveal()
        return true
    }
    @objc func reveal() {
        panel.level = .floating
        panel.orderFrontRegardless()
        if !store.data.pin {
            DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in self?.layer() }
        }
    }
    func showMenu(_ event: NSEvent, _ view: NSView) { NSMenu.popUpContextMenu(menu, with: event, for: view) }
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func add(_ s: String, _ action: Selector) {
            let i = m.addItem(withTitle: s, action: action, keyEquivalent: "")
            i.target = self
        }
        let d = store.data
        add("显示挂件", #selector(reveal))
        add(d.pin ? "放回桌面" : "始终置顶", #selector(pin))
        add("移到屏幕右上角", #selector(home))
        add(d.hidden ? "显示金额" : "隐藏金额", #selector(hideMoney))
        m.addItem(.separator())
        let state = d.run.value(Date(), d.plan).state
        if !d.plan.automatic && (state == "已暂停" || state == "计薪中") {
            add(state == "已暂停" ? "继续计时" : "暂停计时", #selector(toggle))
        }
        if !d.hidden {
            let now = Date()
            let snapshot = d.run.value(now, d.plan)
            let earned = d.plan.dayTotal * d.plan.progress(snapshot.seconds)
            let g = goal(earned)
            let remaining = (g.amount - earned) * 3600 / d.plan.rate
            m.addItem(
                withTitle: "\(g.name) · 还差 ¥\(money(g.amount-earned)) · \(clockText(remaining))", action: nil,
                keyEquivalent: "")
        }
        add("薪资设置…", #selector(settings))
        if !d.plan.automatic { add("重置计时…", #selector(reset)) }
        m.addItem(.separator())
        add("退出秒薪", #selector(quit))
    }
    @objc func pin() { store.togglePin() }
    @objc func home() {
        place()
        reveal()
    }
    @objc func hideMoney() { store.data.hidden.toggle() }
    @objc func toggle() { store.toggleRun() }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func settings() {
        if editor == nil {
            let w = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 376, height: 527), styleMask: [.titled, .closable],
                backing: .buffered, defer: false)
            w.title = "秒薪设置"
            w.isReleasedWhenClosed = false
            w.level = .floating
            w.center()
            editor = w
        }
        if editor?.isVisible != true {
            editor?.contentView = NSHostingView(rootView: SettingsView(store.data))
        }
        NSApp.activate(ignoringOtherApps: true)
        editor?.makeKeyAndOrderFront(nil)
    }
    func apply(_ plan: Plan) {
        guard plan.issue == nil else { return }
        var d = store.data
        d.plan = plan
        d.demo = false
        d.run = .begin(Date(), plan)
        store.data = d
        editor?.close()
        reveal()
    }
    @objc func reset() {
        guard !store.data.plan.automatic else { return }
        let alert = NSAlert()
        alert.messageText = "重置计时？"
        alert.informativeText = "清空本次累计收入，从现在重新计时。保留薪资设置。"
        alert.addButton(withTitle: "重置")
        alert.addButton(withTitle: "取消")
        alert.window.level = .modalPanel
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            store.data.run = Run(anchor: Date())
            editor?.close()
            reveal()
        }
    }
    func applicationWillTerminate(_ notification: Notification) {
        if !store.data.plan.automatic && !store.data.run.paused { store.toggleRun() }
        panel?.saveFrame(usingName: "SecondPayPanel")
    }
}
@main struct SecondPay {
    @MainActor static func main() {
        let app = NSApplication.shared
        #if PREVIEW
            renderAssets()
        #else
            app.delegate = AppHost.shared
            app.run()
        #endif
    }
}
