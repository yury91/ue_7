import SwiftUI

struct ThumbnailCell: View {

    let image: RAWImage
    let isSelected: Bool

    @State private var thumbnail: CGImage?
    @State private var isLoading = false

    private let cellSize: CGFloat = 100

    var body: some View {
        ZStack(alignment: .bottom) {
            // Thumbnail or placeholder
            Group {
                if let thumb = thumbnail {
                    Image(thumb, scale: 1.0, label: Text(image.displayName))
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Rectangle()
                        .fill(Color.fujiCellBackground)
                        .overlay {
                            if isLoading {
                                ProgressView().scaleEffect(0.5).tint(.fujiAccent)
                            } else {
                                Image(systemName: "photo")
                                    .foregroundStyle(.tertiary)
                            }
                        }
                }
            }
            .frame(width: cellSize, height: cellSize)
            .clipped()

            // Filename label
            Text(image.filename)
                .font(.system(size: 9))
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.white)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity)
                .background(.black.opacity(0.55))
        }
        .frame(width: cellSize, height: cellSize)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(isSelected ? Color.fujiAccent : .clear, lineWidth: 2)
        }
        .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
        .task(id: image.url) { await loadThumbnail() }
    }

    private func loadThumbnail() async {
        guard thumbnail == nil else { return }
        isLoading = true
        thumbnail = try? await RAWProcessor.shared.thumbnail(for: image.url)
        isLoading = false
    }
}
