import AppKit
import AppUI
import SwiftUI

@MainActor
final class StudioAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct KaresansuiApp: App {
    @NSApplicationDelegateAdaptor(StudioAppDelegate.self) private var appDelegate
    @State private var viewModel = StudioViewModel()

    var body: some Scene {
        WindowGroup("Karesansui — Modern & Geological Optical Glass Wallpaper Studio") {
            MainStudioView(viewModel: viewModel)
                .frame(minWidth: 940, minHeight: 600)
                .onDisappear {
                    viewModel.shutdownStudio()
                }
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1_220, height: 760)
        .commands {
            StudioCommands(viewModel: viewModel)
        }
    }
}
