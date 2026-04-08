//
//  PantryViewModel.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

@Observable
class PantryViewModel {
    // all ingredients in the pantry
    var items: [PantryIngredient] = [] {
        // on change, update local storage
        didSet {
            print("writing pantry ingredients to pantry.json")
            PersistenceManager.save(items, to: "pantry")
        }
    }
    
    var ingredientSearchResults: [Ingredient] = []
    var isSearchingIngredients: Bool = false
    var ingredientSearchError: Bool = false
    
    var readyToCookRecipes: [SpoonacularRecipeFromIngredients] = []
    var isLoadingReadyToCook: Bool = false
    var readyToCookError: String? = nil
    
    private let service = RecipeService()
    
    init() {
        // try to load from local storage on init
        self.items = PersistenceManager.load([PantryIngredient].self, from: "pantry") ?? []
    }
    
    func searchIngredients(query: String) async {
        // search spoonacular for ingredients using query as the search and load results into ingredientSearchResults
        
        // escape if no query
        guard !query.isEmpty else {
            ingredientSearchResults = []
            return
        }
        
        isSearchingIngredients = true
        ingredientSearchError = false
        do {
            // try to call api
            ingredientSearchResults = try await service.searchIngredients(query: query)
            print("PantryViewModel - searchIngredients: \(ingredientSearchResults.count) results for '\(query)'")
        } catch {
            // if failure, mark error state as true
            print("PantryViewModel - searchIngredients: failed with \(error)")
            ingredientSearchError = true
            ingredientSearchResults = []
        }
        isSearchingIngredients = false
    }

    func fetchReadyToCookRecipes() async {
        // find recipes from to cookk based on items in the pantry and load into readyToCookRecipes
        
        let ingredients = items.map { $0.ingredient }
        guard !ingredients.isEmpty else { return }
        
        isLoadingReadyToCook = true
        readyToCookError = nil
        do {
            // try to call api with ingredients list
            readyToCookRecipes = try await service.searchRecipes(ingredients: ingredients)
            print("PaantryViewModel - fetchReadyToCookRecipes: found \(readyToCookRecipes.count) recipes")
        } catch {
            // update error on failure
            print("PantryViewModel - fetchReadyToCookRecipes: failed with \(error)")
            readyToCookError = "Failed to load recipes."
        }
        isLoadingReadyToCook = false
    }

    func getRecipe(id: Int) async throws -> Recipe {
        // just a wrapper for the service's getRecipe call
        try await service.getRecipe(id: id)
    }
    
    func items(for category: PantryCategory) -> [PantryIngredient] {
        // find all items for a given PantryCategory
        
        // filter items for the given PantryCategory
        let filtered = items.filter { $0.category == category }
        print("filtered \(filtered.count) from pantry for \(category.rawValue)")
        return filtered
    }
    
    func missingIngredients(from recipe: Recipe) -> [RecipeIngredient] {
        // given a recipe, determine which ingredients in the recipe are not in the pantry
        
        // filter recipe.ingredients for ingredients that aren't in self.items
        let missing = recipe.ingredients.filter { recipeIngredient in
            !items.contains { $0.ingredient.id == recipeIngredient.ingredient.id }
        }
        
        print("found \(missing.count) missing ingredients from recipe")
        
        return missing
    }
    
    func notMissingIngredients(from recipe: Recipe) -> [RecipeIngredient] {
        // opposite of missingIngredients
        
        // filter recipe.ingredients for ingredients that are in self.items
        let notMissing = recipe.ingredients.filter { recipeIngredient in
            items.contains { $0.ingredient.id == recipeIngredient.ingredient.id }
        }
        
        print("found \(notMissing.count) non-missing ingredients from recipe")
        
        return notMissing
    }

    func remove(_ item: PantryIngredient) {
        // remove an item from the pantry
        print("removing \(item.ingredient.name) from pantry")
        
        // since everything else is computed, we just remove from self.items
        items.removeAll { $0.id == item.id }
    }
    
    func add(groceryItem: GroceryIngredient) {
        // add a groceryingredient to the pantry. used for when the user clicks "complete" in shopping mode
        
        print("adding \(groceryItem.ingredient.name) to pantry")
        // check self.items to see if this groceryItem's ingredient is the same as the PantryItem's ingredient
        if let index = items.firstIndex(where: { $0.ingredient.id == groceryItem.ingredient.id }) {
            // if the item already exists, just increment the amount
            print("     adding \(groceryItem.amount) to existing item")
            items[index].amount += groceryItem.amount
        } else {
            // otherwise, create a new one and add it to self.items
            print("     adding item for the first time")
            let pantryItem = PantryIngredient(
                ingredient: groceryItem.ingredient,
                amount: groceryItem.amount,
                unit: groceryItem.unit,
                unitShort: groceryItem.unitShort,
                category: PantryCategory.inferred(from: groceryItem.ingredient.aisle)
            )
            items.append(pantryItem)
        }
    }
    
    func add(ingredient: Ingredient, amount: Double, unit: String, unitShort: String, category: PantryCategory) {
        // add an ingredient to pantry. used for manually adding to pantry.
        
        print("adding \(ingredient.name) to pantry manually")
        // check self.items to see if this ingredient is the same as a PantryItem's ingredient
        if let index = items.firstIndex(where: { $0.ingredient.id == ingredient.id }) {
            // if the item already exists, just increment the amount
            print("     item already exists in same category, incrementing amount")
            items[index].amount += amount
            // if the user determined category is different from the existing item's category, use the user selection
            if category != items[index].category {
                print("     existing item was not in the manually added category; updating pantry category")
                items[index].category = category
            }
        } else {
            // otherwise, just add it to the pantry
            print("     adding item for the first time")
            let pantryItem = PantryIngredient(
                ingredient: ingredient,
                amount: amount,
                unit: unit,
                unitShort: unitShort,
                category: category
            )
            items.append(pantryItem)
        }
    }
    
    func subtract(ingredient: Ingredient, amount: Double) {
        // subtract an ingredient from pantry. either decrement the amount or remove it entirely.
        
        // if ingredient not in pantry, escape
        guard let index = items.firstIndex(where: { $0.ingredient.id == ingredient.id }) else { return }
        
        // decrement the amount
        items[index].amount -= amount
        
        // remove if amount exhausted (amount <= 0)
        if items[index].amount <= 0 {
            items.remove(at: index)
        }
    }
}
