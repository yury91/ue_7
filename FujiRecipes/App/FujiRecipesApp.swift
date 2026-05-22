import SwiftUI

@main
struct FujiRecipesApp: App {

    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .frame(minWidth: 960, minHeight: 640)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Import RAW Files…") {
                    store.isShowingImporter = true
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button("Export Selected…") {
                    store.isShowingExporter = true
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(store.selectedIDs.isEmpty)
            }
            CommandGroup(replacing: .help) {}
        }
    }
}
