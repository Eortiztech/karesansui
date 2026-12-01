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
        WindowGroup("Karesansui — Procedural Geology, Optical Glass & Ambient Studio") {
            MainStudioView(viewModel: viewModel)
                .frame(minWidth: 980, minHeight: 640)
                .onDisappear {
                    viewModel.shutdownAudio()
                }
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1_280, height: 810)
        .commands {
            StudioCommands(viewModel: viewModel)
        }
    }
}
