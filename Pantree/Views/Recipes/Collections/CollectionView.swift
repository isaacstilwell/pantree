//
//  CollectionView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/6/26.
//

import SwiftUI

struct CollectionView: View {
    // this page needs a tutorial. store whether or not it has been showen in AppStorage
    @AppStorage("seenCollectionTutorial") private var hasSeenTutorial: Bool = false
    
    @Environment(RecipeViewModel.self) private var recipeViewModel
    let collectionID: UUID // id of collection to display

    @State var showAddRecipes: Bool = false // show add recipes sheet
    @State var showTutorial: Bool = false // show tutorial popup

    private var collection: Collection? { // collection to display
        recipeViewModel.collections.first { $0.id == collectionID }
    }

    var body: some View {
        Group {
            if let collection {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // MARK: - Images
                        // first 4 images shown in a staggered row
                        if !collection.recipes.isEmpty {
                            HStack {
                                Spacer()
                                HStack(spacing: -95) { // a lot of the image should be behind the image above
                                    ForEach(Array(collection.recipes.prefix(4).enumerated()), id: \.element.id) { index, recipe in
                                        AsyncImage(url: recipe.imageURL) { image in
                                            image.resizable().scaledToFill()
                                        } placeholder: {
                                            Color(.systemGray5)
                                        }
                                        .frame(width: 160, height: 160)
                                        .cornerRadius(10)
                                        .clipped()
                                        // invert zIndex so that recipe 0 is on top
                                        .zIndex(Double(4 - index))
                                    }
                                }
                                .frame(height: 160)
                                Spacer()
                            }
                            .padding(.top, 16)
                        }

                        // MARK: - Recipe List
                        if collection.recipes.isEmpty {
                            // if no recipes, prompt users to add them
                            ContentUnavailableView(
                                "No Recipes",
                                systemImage: "fork.knife",
                                description: Text("Add recipes to this collection to see them.")
                            )
                            .padding(.top, 60)
                        } else {
                            // stack of recipe rows
                            LazyVStack(spacing: 0) {
                                ForEach(collection.recipes) { recipe in
                                    NavigationLink(value: recipe) {
                                        CollectionRecipeRow(recipe: recipe)
                                    }
                                    .buttonStyle(.plain)
                                    Divider()
                                }
                            }
                            .padding(.top, 8)
                        }
                    }
                }
                .navigationTitle(collection.name)
                // add recipes sheet displayed if user clicks the plus icon
                .sheet(isPresented: $showAddRecipes) {
                    AddRecipesToCollectionSheet(collection: collection)
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                        .background(.thickMaterial)
                }
                // tutorial
                .alert("Collection", isPresented: $showTutorial) {
                    Button("Dismiss") { }
                } message: {
                    Text("Tap a recipe's \(Image(systemName: "cart.badge.plus")) button to add its missing ingredients to your list.")
                }
                // tutorial only appears once
                .onAppear {
                    if !hasSeenTutorial && collection.recipes.count > 0 {
                        showTutorial = true
                        hasSeenTutorial = true
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(.yellow, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    // show addRecipesSheet when clicked
                    showAddRecipes.toggle()
                } label: {
                    Image(systemName: "plus")
                }
                .foregroundStyle(.primary)
            }
        }
    }
}

// MARK: - Row

private struct CollectionRecipeRow: View {
    // row is a horizontal stack of image, recipe name, mins to cook & servings, and a button to add to cart if not already there
    
    @Environment(GroceryListViewModel.self) private var groceryListViewModel // need to figure out if all ingredients are in cart or not
    @Environment(PantryViewModel.self) private var pantryViewModel // need to figure out if any ingredients are needed
    let recipe: Recipe

    var body: some View {
        HStack(spacing: 12) {
            // image
            AsyncImage(url: recipe.imageURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // title + stats
            VStack(alignment: .leading, spacing: 6) {
                // title
                Text(recipe.title)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    // time to cook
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

            // if nothing missing from pantry, display the normal chevron button
            // otherwise, display an add to cart or remove from cart button
            let missing = pantryViewModel.missingIngredients(from: recipe)
            if missing.count > 0 {
                let allAdded = groceryListViewModel.allIngredientsInCart(missing, recipeId: recipe.id)
                // if everything missing is in cart, display remove from cart button; otherwise display add to cart
                allAdded ? Button {
                    groceryListViewModel.remove(recipe: recipe)
                } label: {
                    Image(systemName: "cart.badge.minus")
                }
                .foregroundStyle(.red)
                : Button {
                    groceryListViewModel.addAll(recipeIngredients: missing, to: recipe)
                } label: {
                    Image(systemName: "cart.badge.plus")
                }
                .foregroundStyle(.primary)
            } else {
                // if nothing is missing, just a chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }
}
