//
//  RecipeView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct RecipeView: View {
    // this view needs a tutorial. store whether or not the user has seen it in AppStorage
    @AppStorage("seenRecipeTutorial") private var hasSeenTutorial: Bool = false
    
    @Environment(GroceryListViewModel.self) private var groceryListViewModel // needs groceryVM to add items to the list
    @Environment(PantryViewModel.self) private var pantryViewModel // needs pantryVM to figure out which items it needs to add to the list
    let recipe: Recipe // recipe this is displaying
    
    @State var showCookedConfirmation: Bool = false // show alert that asks to subtract items from pantry
    @State var showTutorial: Bool = false // show tutorial
    

    var body: some View {
        let notMissing = pantryViewModel.notMissingIngredients(from: recipe) // items that are already in pantry
        let missing = pantryViewModel.missingIngredients(from: recipe) // items that aren't already in pantry
        
        ScrollView {
            // a recipe is a big stack. it has an image, then the title and tags, horizontal list of all ingredients, vertical list of the missing ingredients, then the instructions
            VStack(alignment: .leading, spacing: 0) {
                
                // MARK: - Hero Image
                AsyncImage(url: recipe.imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(.systemGray5)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 280)
                .clipped()

                VStack(alignment: .leading, spacing: 24) {

                    // MARK: - Title + Meta
                    VStack(alignment: .leading, spacing: 12) {
                        Text(recipe.title)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        // number of servings and time to cook
                        HStack(spacing: 16) {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                Text(recipe.formattedTime)
                            }
                            HStack(spacing: 4) {
                                Image(systemName: "person.2")
                                Text("Serves \(recipe.servings)")
                            }
                            if !recipe.dishTypes.isEmpty {
                                HStack(spacing: 4) {
                                    Image(systemName: "fork.knife")
                                    Text(recipe.dishTypes.first!.capitalized)
                                }
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                        // using tags computed property to display tags
                        let activeTags = tagList
                        if !activeTags.isEmpty {
                            // horizontal scroll of the tags
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(activeTags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.yellow.opacity(0.3))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }

                    Divider()

                    // MARK: - Ingredients
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Ingredients")
                            .font(.title2)
                            .fontWeight(.bold)

                        // all ingredients are small cards displayed horizontally to not take up too much space
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(recipe.ingredients) { ingredient in
                                    IngredientCard(ingredient: ingredient)
                                }
                            }
                            .padding(.horizontal, 1)
                        }

                        // vertical list of missing ingredient rows
                        let missing = pantryViewModel.missingIngredients(from: recipe)

                        if !missing.isEmpty {
                            Text("Missing")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .padding(.top, 4)

                            ForEach(missing) { ingredient in
                                IngredientRow(ingredient: ingredient, recipe: recipe)
                            }
                        }
                    }

                    Divider()

                    // MARK: - Instructions
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Instructions")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        // the api sometimes doesn't have formatted instructions into a list, so just display the whole wall of text as a last resort
                        if recipe.steps.isEmpty, let plain = recipe.plainInstructions {
                            Text(plain)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        } else {
                            // otherwise it's a vertical list of steps
                            ForEach(Array(recipe.steps.enumerated()), id: \.offset) { _, step in
                                StepRow(step: step)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.yellow, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar {
            if missing.count > 0 {
                // show an add/remove all from cart button if there are any missing ingredients
                ToolbarItem(placement: .topBarTrailing) {
                    let allAdded = groceryListViewModel.allIngredientsInCart(missing, recipeId: recipe.id)
                    if allAdded {
                        Button {
                            groceryListViewModel.remove(recipe: recipe)
                        } label: {
                            Image(systemName: "cart.badge.minus")
                        }
                        .foregroundStyle(.red)
                    } else {
                        Button {
                            groceryListViewModel.addAll(recipeIngredients: missing, to: recipe)
                        } label: {
                            Image(systemName: "cart.badge.plus")
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                // always show the "Cooked it" button, sicne a user might cook something while missing a few ingredients
                Button {
                    // try to remove ingredients from pantry if user clicks this
                    showCookedConfirmation.toggle()
                } label: {
                    Text("Cooked it?")
                        .fontWeight(.semibold)
                }
                .foregroundStyle(.primary)
            }
        }
        
        // allow the user to remove the ingredients in this recipe from the pantry
        .alert("Remove \(notMissing.count) items from pantry?", isPresented: $showCookedConfirmation) {
            Button("Confirm") {
                for ingredient in notMissing {
                    pantryViewModel.subtract(ingredient: ingredient.ingredient, amount: ingredient.amount)
                }
            }
            Button("Cancel", role: .cancel) { }
        }
        
        // tutorial
        .alert("Recipe view", isPresented: $showTutorial) {
            Button("Dismiss") { }
        } message: {
            Text("Tap \(Image(systemName: "cart.badge.plus")) in the top bar to add all missing ingredients to the grocery list")
        }
        
        // when the view loads for the first time, show the tutorial and then mark hasSeenTutorial as true
        .onAppear {
            if !hasSeenTutorial {
                showTutorial = true
                hasSeenTutorial = true
            }
        }
    }
    
    // computed property containing all of the tags for this recipe
    var tagList: [String] {
        var tags: [String] = []
        if recipe.tags.isVegetarian { tags.append("Vegetarian") }
        if recipe.tags.isVegan { tags.append("Vegan") }
        if recipe.tags.isGlutenFree { tags.append("Gluten Free") }
        if recipe.tags.isDairyFree { tags.append("Dairy Free") }
        if recipe.tags.isHealthy { tags.append("Healthy") }
        if recipe.tags.isCheap { tags.append("Cheap") }
        return tags
    }
}

// MARK: - Ingredient Row

private struct IngredientRow: View {
    // row that contains a picture of the ingredient, the name of the ingredient, and a button to add it to cart
    @Environment(GroceryListViewModel.self) private var groceryListViewModel
    let ingredient: RecipeIngredient
    let recipe: Recipe
    
    var body: some View {
        HStack(spacing: 12) {
            // image
            AsyncImage(url: ingredient.ingredient.imageURL()) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // name of ingredient
            Text(ingredient.ingredient.name.capitalized)
                .font(.body)

            Spacer()
            
            // if ingredient in cart, show a remove from cart button. otherwise show add to cart
            groceryListViewModel.contains(ingredientId: ingredient.ingredient.id, recipeId: recipe.id)
            ? Button {
                print("button: removing \(ingredient.ingredient.name) from \(recipe.title)")
                groceryListViewModel.remove(ingredient: ingredient.ingredient, from: recipe)
            } label: {
                Image(systemName: "cart.badge.minus")
            }
            .foregroundStyle(.red)
            : Button {
                print("button: adding \(ingredient.ingredient.name) to \(recipe.title)")
                groceryListViewModel.add(recipeIngredient: ingredient, to: recipe)
            } label: {
                Image(systemName: "cart.badge.plus")
            }
            .foregroundStyle(.primary)
        }
    }
}

// MARK: - Ingredient Card

private struct IngredientCard: View {
    // card that we display in the list of all ingredients. just an image on top of a name
    let ingredient: RecipeIngredient

    var body: some View {
        VStack(spacing: 6) {
            // iamge
            AsyncImage(url: ingredient.ingredient.imageURL()) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // name
            Text(ingredient.ingredient.name.capitalized)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: 64)
        }
    }
}

// MARK: - Step Row

private struct StepRow: View {
    // horizontal step - the index of the instruction, then the text
    let step: InstructionStep

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // index
            Text("\(step.number)")
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.yellow)
                .clipShape(Circle())

            // step instruction
            Text(step.text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            
            // looks a little better with some whitespace to parallel the step index
            Spacer()
        }
    }
}

#Preview {
    NavigationStack {
        RecipeView(recipe: Recipe(from: search1[0]))
            .environment(GroceryListViewModel())
            .environment(PantryViewModel())
    }
}
