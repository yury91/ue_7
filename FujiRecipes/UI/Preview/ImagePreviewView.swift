import SwiftUI

struct ImagePreviewView: View {

    @Environment(AppStore.self) private var store
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var renderTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.fujiBackground

            if let cgImage = store.previewImage {
                Image(cgImage, scale: 1.0, label: Text("Preview"))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(magnifyGesture)
                    .gesture(dragGesture)
                    .onTapGesture(count: 2) { resetZoom() }
            } else if store.isRendering {
                VStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.fujiAccent)
                    Text("Rendering…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if store.images.isEmpty {
                emptyState
            } else {
                Text("Select an image")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
        }
        .clipped()
        .onChange(of: store.primarySelection?.id) { _, _ in triggerRender() }
        .onChange(of: store.selectedRecipe.id)    { _, _ in triggerRender() }
        // Recipe parameter changes also need a re-render
        .onChange(of: store.selectedRecipe) { _, _ in triggerRender() }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 56, weight: .ultraLight))
                .foregroundStyle(.tertiary)
            Text("Import Fujifilm RAW Files")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Drag & drop .RAF files or use ⌘O")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Render

    private func triggerRender() {
        renderTask?.cancel()
        guard let image = store.primarySelection else {
            store.previewImage = nil
            return
        }
        store.isRendering = true
        let recipe = store.selectedRecipe
        let url = image.url

        renderTask = Task {
            do {
                let raw       = try await RAWProcessor.shared.decodeRAW(url: url)
                let processed = await RecipeEngine.shared.apply(recipe: recipe, to: raw)
                let preview   = processed.scaledForPreview(maxDimension: 2000)
                let cgImage   = try await RAWProcessor.shared.renderToCGImage(preview)
                if !Task.isCancelled {
                    store.previewImage = cgImage
                    store.isRendering  = false
                }
            } catch {
                if !Task.isCancelled {
                    store.isRendering = false
                }
            }
        }
    }

    // MARK: - Gestures

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                scale = max(0.5, min(10.0, value.magnification))
            }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = value.translation
            }
    }

    private func resetZoom() {
        withAnimation(.spring(duration: 0.3)) {
            scale  = 1.0
            offset = .zero
        }
    }
}
