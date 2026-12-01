import AppKit
import SwiftUI

/// Manages native macOS floating utility `NSPanel` windows for popped-out studio modules.
@MainActor
public final class FloatingModulePanelController: NSObject, NSWindowDelegate {
    private var panels: [WorkspaceModuleID: NSPanel] = [:]
    public var onPanelClosed: ((WorkspaceModuleID) -> Void)?

    override public init() {
        super.init()
    }

    public func togglePopOut(module: WorkspaceModuleID, viewModel: StudioViewModel) {
        if let existing = panels[module], existing.isVisible {
            existing.close()
            panels.removeValue(forKey: module)
            viewModel.layoutManager.markDocked(module)
            return
        }

        let panel = makeUtilityPanel(for: module, viewModel: viewModel)
        panels[module] = panel
        viewModel.layoutManager.markPoppedOut(module)
        panel.makeKeyAndOrderFront(nil)
    }

    public func dockModule(_ module: WorkspaceModuleID, viewModel: StudioViewModel) {
        if let panel = panels.removeValue(forKey: module) {
            panel.delegate = nil
            panel.close()
        }
        viewModel.layoutManager.markDocked(module)
    }

    public func dockAll(viewModel: StudioViewModel) {
        let openPanels = panels
        panels.removeAll()
        for (mod, panel) in openPanels {
            panel.delegate = nil
            panel.close()
            viewModel.layoutManager.markDocked(mod)
        }
    }

    public func windowWillClose(_ notification: Notification) {
        guard let closingPanel = notification.object as? NSPanel else { return }
        if let entry = panels.first(where: { $0.value === closingPanel }) {
            let module = entry.key
            panels.removeValue(forKey: module)
            onPanelClosed?(module)
        }
    }

    private func makeUtilityPanel(
        for module: WorkspaceModuleID,
        viewModel: StudioViewModel
    ) -> NSPanel {
        let style: NSWindow.StyleMask = [.titled, .closable, .utilityWindow, .resizable]
        let indexOffset = CGFloat(panels.count % 5) * 26.0
        let initialRect = NSRect(x: 110 + indexOffset, y: 220 - indexOffset, width: 304, height: 340)

        let panel = NSPanel(
            contentRect: initialRect,
            styleMask: style,
            backing: .buffered,
            defer: false
        )
        panel.title = module.title
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.delegate = self

        let hostView = NSHostingView(
            rootView: FloatingModulePanelRootView(module: module, viewModel: viewModel)
        )
        panel.contentView = hostView
        return panel
    }
}

private struct FloatingModulePanelRootView: View {
    let module: WorkspaceModuleID
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(module.headerBadge, systemImage: module.symbolName)
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.55)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        viewModel.dockFloatingModule(module)
                    } label: {
                        Label("Dock", systemImage: "pip.enter")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Dock module back into the trailing inspector")
                }

                HairlineDivider()

                ModuleContentBodyView(module: module, viewModel: viewModel)
            }
            .padding(12)
        }
        .controlSize(.small)
        .frame(minWidth: 286, idealWidth: 304, minHeight: 190)
        .background(.ultraThinMaterial)
    }
}
