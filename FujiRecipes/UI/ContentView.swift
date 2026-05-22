import SwiftUI

struct ContentView: View {

    @Environment(AppStore.self) private var store
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            RecipePanelView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 300)
        } detail: {
            VStack(spacing: 0) {
                ImagePreviewView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()

                ImageBrowserView()
                    .frame(height: 130)
            }
            .background(Color.fujiBackground)
        }
        .navigationSplitViewStyle(.prominentDetail)
        .background(Color.fujiBackground)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                importButton
            }
            ToolbarItemGroup(placement: .primaryAction) {
                exportButton
            }
        }
        .fileImporter(
            isPresented: Binding(
                get: { store.isShowingImporter },
                set: { store.isShowingImporter = $0 }
            ),
            allowedContentTypes: [.rawImage, .image],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                let accessed = urls.filter { $0.startAccessingSecurityScopedResource() }
                store.importURLs(accessed)
            case .failure:
                break
            }
        }
        .sheet(isPresented: Binding(
            get: { store.isShowingExporter },
            set: { store.isShowingExporter = $0 }
        )) {
            ExportSheetView()
                .environment(store)
        }
    }

    private var importButton: some View {
        Button {
            store.isShowingImporter = true
        } label: {
            Label("Import", systemImage: "square.and.arrow.down")
        }
        .help("Import RAW files (⌘O)")
    }

    private var exportButton: some View {
        Button {
            store.isShowingExporter = true
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
        .disabled(store.selectedIDs.isEmpty)
        .help("Export selected images (⇧⌘E)")
    }
}
