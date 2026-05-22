import SwiftUI
import UniformTypeIdentifiers

struct ImageBrowserView: View {

    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 6) {
                ForEach(store.images) { image in
                    ThumbnailCell(image: image,
                                  isSelected: store.selectedIDs.contains(image.id))
                        .onTapGesture {
                            store.selectedIDs = [image.id]
                        }
                        .contextMenu { contextMenu(for: image) }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity)
        .background(Color.fujiBrowserBackground)
        .dropDestination(for: URL.self) { urls, _ in
            let rafURLs = urls.filter {
                $0.pathExtension.lowercased() == "raf" ||
                $0.pathExtension.lowercased() == "jpg"
            }
            guard !rafURLs.isEmpty else { return false }
            store.importURLs(rafURLs)
            return true
        }
    }

    @ViewBuilder
    private func contextMenu(for image: RAWImage) -> some View {
        Button("Select") { store.selectedIDs = [image.id] }
        Button("Reveal in Finder") {
            NSWorkspace.shared.activateFileViewerSelecting([image.url])
        }
        Divider()
        Button("Remove from List", role: .destructive) { store.remove(image) }
    }
}
