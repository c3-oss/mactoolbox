import ServiceManagement
import SwiftUI

@main
struct MacToolbox: App {
    @NSApplicationDelegateAdaptor(Host.self) var host
    var body: some Scene {
        MenuBarExtra("MacToolbox", image: "MenuBarTemplate") {
            Button("Open MacToolbox") { host.open() }.keyboardShortcut("o")
            Divider()
            Button("Check for Updates") { host.updates.check() }
            Toggle("Launch at Login", isOn: Binding(get: { host.login }, set: host.setLogin))
            Divider()
            Button("About MacToolbox") {
                NSApp.activate()
                NSApp.orderFrontStandardAboutPanel(nil)
            }
            Button("Quit MacToolbox") { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
    }
}

@MainActor
final class Host: NSObject, NSApplicationDelegate, ObservableObject, NSWindowDelegate {
    @Published var login = SMAppService.mainApp.status == .enabled
    private var catalog: NSWindow?
    private var sessions: [NSWindow: ActionModel] = [:]
    private var incoming: [URL] = []
    private var handoff: Task<Void, Never>?
    let updates = Updates()
    func applicationDidFinishLaunching(_ notification: Notification) {
        if incoming.isEmpty && sessions.isEmpty && !UserDefaults.standard.bool(forKey: "catalogSeen") { open() }
        updates.start()
    }
    func applicationDidBecomeActive(_ notification: Notification) { login = SMAppService.mainApp.status == .enabled }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if incoming.isEmpty && sessions.isEmpty { open() }
        return true
    }
    func setLogin(_ value: Bool) {
        let service = SMAppService.mainApp
        do {
            if value {
                if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else {
                try service.unregister()
            }
        } catch { NSAlert(error: error).runModal() }
        login = service.status == .enabled
    }
    private func makeWindow<V: View>(_ title: String, _ view: V) -> NSWindow {
        let controller = NSHostingController(rootView: view)
        let w = NSWindow(contentViewController: controller)
        w.isReleasedWhenClosed = false
        w.title = title
        w.styleMask = [.titled, .closable, .miniaturizable]
        w.setContentSize(controller.view.fittingSize)
        w.center()
        return w
    }
    func open() {
        if catalog == nil { catalog = makeWindow("MacToolbox", Catalog(host: self)) }
        UserDefaults.standard.set(true, forKey: "catalogSeen")
        NSApp.activate()
        catalog?.makeKeyAndOrderFront(nil)
    }
    func application(_ application: NSApplication, open urls: [URL]) {
        let files = urls.filter(\.isFileURL)
        guard !files.isEmpty else { return }
        // Launch Services may deliver a mixed selection in separate events by type.
        incoming.append(contentsOf: files)
        updates.busy = true
        handoff?.cancel()
        handoff = Task {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            presentSelection()
        }
    }
    private func presentSelection() {
        let model = ActionModel(incoming)
        incoming.removeAll()
        let w = makeWindow("MacToolbox Transform", Panel(model: model))
        model.window = w
        w.delegate = self
        sessions[w] = model
        NSApp.activate()
        w.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification: Notification) {
        if let w = notification.object as? NSWindow { sessions.removeValue(forKey: w)?.stop() }
        updates.busy = !incoming.isEmpty || !sessions.isEmpty
    }
}
struct Tool: Identifiable {
    let id: String
    let title: String
    let icon: String
    let summary: String
    let instructions: [String]
    static let all = [
        Tool(
            id: "transform", title: "Transform", icon: "ToolIcon",
            summary: "Convert, compress, or resize images in Finder.",
            instructions: [
                "Select one or more images in Finder.", "Right-click and choose Quick Actions → MacToolbox Transform.",
                "Choose a preset or select Customize to combine format, scale, and quality.",
            ])
    ]
}
struct Catalog: View {
    @ObservedObject var host: Host
    @State private var selected: String? = Tool.all.first?.id
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Tools").font(.headline).foregroundStyle(.secondary).padding(.horizontal, 10)
                ForEach(Tool.all) { tool in
                    sidebarItem(tool.id) { Label(tool.title, image: tool.icon) }
                }
                Spacer()
                Divider()
                sidebarItem(nil) { Label("Settings", systemImage: "gearshape") }
                    .keyboardShortcut(",", modifiers: .command)
            }.padding(14).frame(width: 168).background(.thinMaterial)
            Divider()
            if selected == nil {
                ToolboxSettings(host: host)
            } else if let tool = Tool.all.first(where: { $0.id == selected }) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(tool.title).font(.largeTitle.bold())
                    Text(tool.summary).foregroundStyle(.secondary)
                    Divider()
                    ForEach(tool.instructions.indices, id: \.self) { i in
                        Label(tool.instructions[i], systemImage: "\(i+1).circle").fixedSize(
                            horizontal: false, vertical: true)
                    }
                    Spacer()
                    Text("Missing the action? Enable it under Finder extensions.").font(.callout).foregroundStyle(
                        .secondary)
                    Button("Open System Settings") { SMAppService.openSystemSettingsLoginItems() }
                }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.frame(width: 600, height: 380)
    }

    private func sidebarItem<Content: View>(_ id: String?, @ViewBuilder label: () -> Content) -> some View {
        Button {
            selected = id
        } label: {
            label().frame(maxWidth: .infinity, alignment: .leading).padding(10)
                .background(
                    selected == id ? Color.secondary.opacity(0.2) : .clear,
                    in: RoundedRectangle(cornerRadius: 8)
                )
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct ToolboxSettings: View {
    @ObservedObject var host: Host
    @State private var automaticChecks: Bool

    init(host: Host) {
        self.host = host
        _automaticChecks = State(initialValue: host.updates.automaticChecks)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings").font(.largeTitle.bold())
            Text("General").font(.headline).foregroundStyle(.secondary)
            Toggle("Launch at Login", isOn: Binding(get: { host.login }, set: host.setLogin))
            Divider()
            Text("Updates").font(.headline).foregroundStyle(.secondary)
            Toggle("Automatically Check for Updates", isOn: $automaticChecks)
                .onChange(of: automaticChecks) { _, enabled in host.updates.automaticChecks = enabled }
            Text("MacToolbox checks once a day while it’s running. You choose when to install each update.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Check for Updates") { host.updates.check() }
                Spacer()
                if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                    Text("Version \(version)").font(.callout).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }.padding(24).frame(maxWidth: .infinity, alignment: .leading).toggleStyle(.switch)
    }
}
