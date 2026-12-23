import SwiftUI

/// Entry point for the macOS menu bar utility app.
@main
struct MenuBarRulerApp: App {
    @State private var panelController = RulerPanelController()

    var body: some Scene {
        MenuBarExtra("menuBarRuler", systemImage: "ruler") {
            MenuContent(controller: panelController, state: panelController.state)
        }
        .menuBarExtraStyle(.window)
    }
}
