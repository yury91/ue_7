import Foundation

enum RecipeStore {

    // Returns built-in recipes bundled with the app.
    // Falls back to [Recipe.default] if the JSON is missing or malformed.
    static func loadBuiltIn() -> [Recipe] {
        guard let url = Bundle.main.url(forResource: "builtin_recipes",
                                        withExtension: "json",
                                        subdirectory: "Recipes")
        else { return [.default] }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([Recipe].self, from: data)
        } catch {
            assertionFailure("Failed to decode built-in recipes: \(error)")
            return [.default]
        }
    }

    // Persist user-created recipes to the app's Application Support folder.
    static var userRecipesURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory,
                                           in: .userDomainMask)[0]
            .appending(path: "FujiRecipes", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir,
                                                 withIntermediateDirectories: true)
        return dir.appending(path: "user_recipes.json")
    }

    static func loadUserRecipes() -> [Recipe] {
        guard let data = try? Data(contentsOf: userRecipesURL) else { return [] }
        return (try? JSONDecoder().decode([Recipe].self, from: data)) ?? []
    }

    static func saveUserRecipes(_ recipes: [Recipe]) throws {
        let data = try JSONEncoder().encode(recipes)
        try data.write(to: userRecipesURL, options: .atomicWrite)
    }
}
