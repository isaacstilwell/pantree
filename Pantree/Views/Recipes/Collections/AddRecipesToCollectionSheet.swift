//
//  AddRecipesToCollectionSheet.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/7/26.
//


import SwiftUI

struct AddRecipesToCollectionSheet: View {
    // sheet for adding multiple recipes to a collection. inspired by spotify
    
    @Environment(RecipeViewModel.self) private var recipeViewModel
    @Environment(\.dismiss) private var dismiss

    let collection: Collection

    @State private var selectedIDs: Set<Int> = [] // recipes already in the collection
    @State private var searchQuery: String = "" // search state
    @State private var searchTask: Task<Void, Never>? = nil // debouncing task state

    private var displayedRecipes: [Recipe] {
        if searchQuery.isEmpty {
            // show cached recipes if no search query
            return recipeViewModel.sections.flatMap(\.recipes)
        } else {
            // otherwise show searchResults
            return recipeViewModel.searchResults
        }
    }

    var body: some View {
        NavigationStack {
            if !searchQuery.isEmpty && recipeViewModel.isSearching {
                ProgressView() // show spinner while searching by query
            } else if !searchQuery.isEmpty && recipeViewModel.searchResults.isEmpty {
                ContentUnavailableView.search(text: searchQuery) // if search fails, show an error
            } else if searchQuery.isEmpty && displayedRecipes.isEmpty {
                ProgressView() // if not searching but no displayedRecipes, it means we're still getting the sections, so show spinner
            } else {
                // otherwise, show a list of recipes
                List(displayedRecipes) { recipe in
                    RecipeRow(
                        recipe: recipe,
                        isSelected: selectedIDs.contains(recipe.id) // controls whether it's checked off or not
                    ) {
                        toggle(recipe) // on click toggled recipe
                    }
                }
                .listStyle(.plain)
                .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search recipes") // search bar
                .onChange(of: searchQuery) { _, newValue in
                    // debouncing (same as before)
                    searchTask?.cancel()
                    searchTask = Task {
                        try? await Task.sleep(for: .milliseconds(400))
                        guard !Task.isCancelled else { return }
                        await recipeViewModel.search(query: newValue)
                    }
                }
                .navigationTitle("Add Recipe")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        .task {
            // if no sections, load them (same as allview)
            if recipeViewModel.sections.isEmpty {
                await recipeViewModel.loadSections()
            }
        }
        .onAppear { loadSelectedRecipes() }
    }

    // MARK: - Helpers

    private func loadSelectedRecipes() {
        // populate the selected recipes set for initial display
        selectedIDs = Set(collection.recipes.map(\.id))
    }

    private func toggle(_ recipe: Recipe) {
        // add or remove recipe from the collection (happens on click)
        if selectedIDs.contains(recipe.id) {
            selectedIDs.remove(recipe.id)
            recipeViewModel.removeRecipe(recipe, from: collection.id)
        } else {
            selectedIDs.insert(recipe.id)
            recipeViewModel.addRecipe(recipe, to: collection.id)
        }
    }
}

// MARK: - Row

private struct RecipeRow: View {
    let recipe: Recipe
    let isSelected: Bool // checkmark or not
    let onTap: () -> Void // callback to call when tapped

    var body: some View {
        // callback when row is clicked
        Button(action: onTap) {
            // row consists of image, recipe title, recipe stats, and a checkmark indicating if it's in the collection
            HStack(spacing: 12) {
                // image
                AsyncImage(url: recipe.imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(.systemGray5)
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                // title + stats
                VStack(alignment: .leading, spacing: 3) {
                    // title
                    Text(recipe.title)
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    
                    //stats
                    HStack(spacing: 8) {
                        // cook time
                        HStack(spacing: 3) {
                            Image(systemName: "clock")
                            Text(recipe.formattedTime)
                        }
                        // servings
                        HStack(spacing: 3) {
                            Image(systemName: "person.2")
                            Text("Serves \(recipe.servings)")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()
                
                // custom checkmark (same as addToCollectionSheet)
                ZStack {
                    Circle()
                        .fill(isSelected ? .yellow : .clear)
                        .stroke(Color(.black), lineWidth: 1.5) // outline for contrast
                        .frame(width: 26, height: 26)

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black)
                    }
                }
                .animation(.spring(duration: 0.2), value: isSelected)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
