//
//  ReadyToCookSheet.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//


import SwiftUI

struct ReadyToCookSheet: View {
    @Environment(PantryViewModel.self) private var pantryViewModel
    @Environment(\.dismiss) private var dismiss

    var onRecipeSelected: (Recipe) -> Void // callback (writes recipe to selectedRecipe)

    @State private var loadingRecipeID: Int? = nil
    @State private var loadError: String? = nil

    var body: some View {
        NavigationStack {
            Group {
                // show progress indicator while searching
                if pantryViewModel.isLoadingReadyToCook {
                    ProgressView("Finding recipes…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = pantryViewModel.readyToCookError {
                    // show error if failure
                    ContentUnavailableView(
                        "Something went wrong",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else if pantryViewModel.readyToCookRecipes.isEmpty {
                    // show no search results if no failure but results empty
                    ContentUnavailableView(
                        "No Recipes Found",
                        systemImage: "frying.pan",
                        description: Text("Try adding more ingredients to your pantry.")
                    )
                } else {
                    // load results into view
                    List(pantryViewModel.readyToCookRecipes, id: \.id) { minimalRecipe in
                        ReadyToCookRow(
                            minimalRecipe: minimalRecipe,
                            isLoading: loadingRecipeID == minimalRecipe.id
                        ) {
                            Task { await loadAndSelect(minimalRecipe) }
                        }
                        .listRowInsets(EdgeInsets())
                        .disabled(loadingRecipeID != nil)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Ready to Cook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            
            // error for if recipes load, but clicking a recipe throws an error
            .alert("Connection Error", isPresented: Binding(
                get: { loadError != nil },
                set: { if !$0 { loadError = nil } }
            )) {
                Button("OK") { loadError = nil }
            } message: {
                Text(loadError ?? "")
            }
        }
        .task {
            await pantryViewModel.fetchReadyToCookRecipes()
        }
    }

    private func loadAndSelect(_ minimalRecipe: SpoonacularRecipeFromIngredients) async {
        // query spoonacular to get full info for a minimalRecipe returned by the ingredients api
        // if successful query, close the sheeet and open the recipeview
        
        guard loadingRecipeID == nil else { return }
        loadingRecipeID = minimalRecipe.id
        do {
            // get the recipe from spoonacular
            let recipe = try await pantryViewModel.getRecipe(id: minimalRecipe.id)
            dismiss()
            try? await Task.sleep(for: .milliseconds(350)) // wait for dismiss to finish
            onRecipeSelected(recipe) // call callback
        } catch {
            // display the popup if failure
            self.loadError = "Couldn't load recipe: \(error)"
            print("ReadyToCookSheet: error fetching recipe \(minimalRecipe.id): \(error)")
        }
        loadingRecipeID = nil
    }
}

// MARK: - Row

private struct ReadyToCookRow: View {
    // row is an image, then name + # missing ingredients, then a button to click it or a progress view if clicked
    
    let minimalRecipe: SpoonacularRecipeFromIngredients
    let isLoading: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // image
                Group {
                    if let imageString = minimalRecipe.image, let url = URL(string: imageString) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color(.systemGray5)
                        }
                    } else {
                        Color(.systemGray5)
                    }
                }
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                // name and # of missing ingredients
                VStack(alignment: .leading, spacing: 4) {
                    Text(minimalRecipe.title)
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    Text("\(minimalRecipe.missedIngredientCount) missing ingredient\(minimalRecipe.missedIngredientCount == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundStyle(minimalRecipe.missedIngredientCount == 0 ? .green : .secondary)
                }

                Spacer()
                
                if isLoading {
                    // display spinner when closing the sheet and opening recipe
                    ProgressView()
                        .padding(.trailing, 4)
                } else {
                    // display arrow otherwise
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}
