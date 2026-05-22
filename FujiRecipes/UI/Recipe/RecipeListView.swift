import SwiftUI

struct RecipeListView: View {

    @Environment(AppStore.self) private var store

    var body: some View {
        List(selection: Binding(
            get: { store.selectedRecipe.id },
            set: { id in
                if let r = store.allRecipes.first(where: { $0.id == id }) {
                    store.selectedRecipe = r
                }
            }
        )) {
            if !store.builtInRecipes.isEmpty {
                Section("Built-in") {
                    ForEach(store.builtInRecipes) { recipe in
                        RecipeRow(recipe: recipe)
                            .tag(recipe.id)
                    }
                }
            }
            if !store.userRecipes.isEmpty {
                Section("My Recipes") {
                    ForEach(store.userRecipes) { recipe in
                        RecipeRow(recipe: recipe)
                            .tag(recipe.id)
                            .contextMenu {
                                Button("Delete", role: .destructive) {
                                    store.deleteUserRecipe(recipe)
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(Color.fujiSidebarBackground)
        .frame(minHeight: 120, idealHeight: 180)
    }
}

private struct RecipeRow: View {

    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(recipe.name)
                .font(.system(size: 12, weight: .medium))
            HStack(spacing: 4) {
                Text(recipe.filmSimulation.displayName)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                if let author = recipe.author {
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text(author)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
