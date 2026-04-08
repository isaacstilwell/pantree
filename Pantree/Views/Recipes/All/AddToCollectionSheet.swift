//
//  AddToCollectionSheet.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/7/26.
//

import SwiftUI

struct AddToCollectionSheet: View {
    @Environment(RecipeViewModel.self) private var recipeViewModel // need RVM for collections
    @Environment(\.dismiss) private var dismiss // this is a sheet, so we want to be able to close it

    let recipe: Recipe // recipe this sheet adds

    @State private var selectedIDs: Set<UUID> = [] // ids of collections that already have this recipe inside

    var body: some View {
        NavigationStack {
            // just a list of collections as rows (this is based on spotify playlists)
            List(recipeViewModel.collections) { collection in
                CollectionRow(
                    collection: collection,
                    isSelected: selectedIDs.contains(collection.id) // isSelected based on selectedIds
                ) {
                    // add that recipe to the collection and mark show the checkmark
                    toggle(collection)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Add to Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear { loadExistingCollections() }
    }

    // MARK: - Helpers

    private func loadExistingCollections() {
        // get ids of all collections that contain the recipe being added
        selectedIDs = Set(
            recipeViewModel.collections
                .filter { $0.recipes.contains(where: { $0.id == recipe.id }) }
                .map(\.id)
        )
    }

    private func toggle(_ collection: Collection) {
        // add or remove recipe from collection
        if selectedIDs.contains(collection.id) {
            selectedIDs.remove(collection.id)
            recipeViewModel.removeRecipe(recipe, from: collection.id)
        } else {
            selectedIDs.insert(collection.id)
            recipeViewModel.addRecipe(recipe, to: collection.id)
        }
    }
}

// MARK: - Row

private struct CollectionRow: View {
    let collection: Collection
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        // the rows are hstacks containing an image, the name and # of recipes in that collection, and the checkmark
        Button(action: onTap) {
            HStack(spacing: 12) {
                // display the image if it exists, or a placeholder if not
                Group {
                    if let url = collection.recipes.first?.imageURL {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color(.systemGray5)
                        }
                    } else {
                        Color(.systemGray5)
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                // collection name above the # of recipes inside
                VStack(alignment: .leading, spacing: 3) {
                    Text(collection.name)
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text("\(collection.recipes.count) Recipes")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                
                // checkmark at the end. custom because the yellow is hard to see against the white background otherwise, so we want black on the outside always
                ZStack {
                    Circle()
                        .fill(isSelected ? .yellow : .clear)
                        .stroke(Color(.black), lineWidth: 1.5)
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
