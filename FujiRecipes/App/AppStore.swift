import SwiftUI
import Observation

@Observable
final class AppStore {

    // MARK: - Image Library
    var images: [RAWImage] = []
    var selectedIDs: Set<UUID> = []

    // MARK: - Recipes
    var builtInRecipes: [Recipe] = []
    var userRecipes: [Recipe] = []
    var selectedRecipe: Recipe = .default

    // MARK: - Export
    var exportSettings = ExportSettings()
    var isExporting = false
    var exportProgress: Double = 0    // 0.0–1.0
    var exportResults: [ExportResult] = []

    // MARK: - UI State
    var isShowingImporter = false
    var isShowingExporter = false
    var previewImage: CGImage?        // rendered preview for primary selection
    var isRendering = false

    // MARK: - Derived

    var allRecipes: [Recipe] { builtInRecipes + userRecipes }

    var primarySelection: RAWImage? {
        guard let id = selectedIDs.first else { return nil }
        return images.first { $0.id == id }
    }

    var selectedImages: [RAWImage] {
        images.filter { selectedIDs.contains($0.id) }
    }

    // MARK: - Init

    init() {
        builtInRecipes = RecipeStore.loadBuiltIn()
        userRecipes    = RecipeStore.loadUserRecipes()
        selectedRecipe = builtInRecipes.first ?? .default
    }

    // MARK: - Image Management

    func importURLs(_ urls: [URL]) {
        let new = urls
            .filter { url in !images.contains { $0.url == url } }
            .map { RAWImage(url: $0) }
        images.append(contentsOf: new)
        if selectedIDs.isEmpty, let first = new.first {
            selectedIDs = [first.id]
        }
    }

    func remove(_ image: RAWImage) {
        images.removeAll { $0.id == image.id }
        selectedIDs.remove(image.id)
    }

    // MARK: - Recipe Management

    func addUserRecipe(_ recipe: Recipe) {
        userRecipes.append(recipe)
        try? RecipeStore.saveUserRecipes(userRecipes)
    }

    func deleteUserRecipe(_ recipe: Recipe) {
        userRecipes.removeAll { $0.id == recipe.id }
        try? RecipeStore.saveUserRecipes(userRecipes)
    }

    // MARK: - Export Jobs

    func makeExportJobs(customFolder: URL? = nil) -> [ExportJob] {
        selectedImages.map { img in
            ExportJob(
                id: UUID(),
                sourceURL: img.url,
                outputURL: exportSettings.outputURL(for: img.url, customFolder: customFolder),
                recipe: selectedRecipe,
                settings: exportSettings
            )
        }
    }
}
