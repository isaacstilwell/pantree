//
//  GroceryListViewModel.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

@Observable
class GroceryListViewModel {
    // class containing all of the logic and state for the grocery list
    
    // array of standalone ingredients (manually added)
    var standaloneItems: [GroceryIngredient] = [] {
        // when updated, write to local file
        didSet {
            print("updating local save json for standalone items")
            PersistenceManager.save(standaloneItems, to: "grocery_standalone")
        }
    }
    
    // array of recipe ingredients
    var recipeItems: [GroceryRecipe] = [] {
        // when updated ,write to local file
        didSet {
            print("updaing local save json for recipe items")
            PersistenceManager.save(recipeItems, to: "grocery_recipes")
        }
    }
    
    var isShoppingMode: Bool = false // whether or not we're in shopping mode

    // computed property that contains all of the items in the list accross recipes and standalone items
    var allItems: [GroceryIngredient] {
        standaloneItems + recipeItems.flatMap { $0.items }
    }
    
    var ingredientSearchResults: [Ingredient] = [] // results for searching an ingredient
    var isSearchingIngredients: Bool = false // search status
    var ingredientSearchError: Bool = false // error status
    
    private let service = RecipeService()
    
    init() {
        // try to load from save on initialization
        self.standaloneItems = PersistenceManager.load([GroceryIngredient].self, from: "grocery_standalone") ?? []
        self.recipeItems = PersistenceManager.load([GroceryRecipe].self, from: "grocery_recipes") ?? []
    }
    
    // MARK: - API calls

    func searchIngredients(query: String) async {
        // search ingredients from a query string and load results into ingredientSearchResults
        
        // only search if query isn't empty
        guard !query.isEmpty else {
            ingredientSearchResults = []
            return
        }
        
        isSearchingIngredients = true
        ingredientSearchError = false
        do {
            // try to call api
            ingredientSearchResults = try await service.searchIngredients(query: query)
            print("GroceryListViewModel - searchIngredients: \(ingredientSearchResults.count) results for '\(query)'")
        } catch {
            // update error state on fail
            print("GroceryListViewModel - searchIngredients: failed with \(error)")
            ingredientSearchError = true
            ingredientSearchResults = []
        }
        isSearchingIngredients = false
    }
    
    // MARK: - membership checking functions
    
    func contains(ingredientId: Int, recipeId: Int) -> Bool {
        // checks if a certain ingredient id is in the ingredients for a certain recipe in the list
        
        let res = recipeItems
            .first { $0.recipe.id == recipeId }? // find recipe with recipeId
            .items
            .contains { $0.ingredient.id == ingredientId } ?? false // check if that ingredient's id is in the ingredients of the recipe. if anything fails, the ingredient isn't there
        
        print("ingredient \(ingredientId) from recipe \(recipeId) in cart?: \(res)")
        
        return res
    }
    
    func allIngredientsInCart(_ ingredients: [RecipeIngredient], recipeId: Int) -> Bool {
        // checks if all items in `ingredients` are in the recipe with id recipeId
        
        // check by just checking each ingredient in self.contains
        let res = ingredients.allSatisfy { contains(ingredientId: $0.ingredient.id, recipeId: recipeId) }
        
        print("all \(ingredients.count) ingredients from \(recipeId) in cart?: \(res)")
        
        return res
    }
    
    // MARK: - add functions
    
    func add(standaloneItem: Ingredient, amount: Double, unit: String, unitShort: String) {
        // add a stingle standalone item with to the list of standalone items
        
        print("adding \(standaloneItem.name) to cart")
        if let index = standaloneItems.firstIndex(where: { $0.ingredient.id == standaloneItem.id }) {
            print("     item already exists, incrementing amount")
            // if item already exists in the cart, increment by `amount`
            // note: if the api was cheaper, i'd call RecipeService.convertAmount here
            standaloneItems[index].amount += amount
        } else {
            // otherwise, create the groceryIngredient and add to standaloneItems list
            print("     item does not exist, adding new")
            let groceryIngredient = GroceryIngredient(
                ingredient: standaloneItem,
                amount: amount,
                unit: unit,
                unitShort: unitShort
            )
            standaloneItems.append(groceryIngredient)
        }
    }
    
    func add(recipeIngredient: RecipeIngredient, to recipe: Recipe) {
        // add a single ingredient to a recipe
        
        print("adding \(recipeIngredient.ingredient.name) for recipe \(recipe.title) to cart")
        // create the object for the ingredient
        let groceryIngredient = GroceryIngredient(
            ingredient: recipeIngredient.ingredient,
            amount: recipeIngredient.amount,
            unit: recipeIngredient.unit,
            unitShort: recipeIngredient.unitShort
        )
        if let index = recipeItems.firstIndex(where: { $0.recipe.id == recipe.id }) {
            // if we can find the recipe, just add the ingredient obj to recipe.items
            print("     adding ingredient to existing GroceryRecipe in cart")
            recipeItems[index].items.append(groceryIngredient)
        } else {
            // if we can't find the recipe, create a new recipe and initialize recipe.items to an array that includes the ingredient obj
            print("     recipe does not exist in cart, creating new GroceryRecipe")
            recipeItems.append(GroceryRecipe(recipe: recipe, items: [groceryIngredient]))
        }
    }
    
    func addAll(recipeIngredients ingredients: [RecipeIngredient], to recipe: Recipe) {
        // add all ingredients from a list that aren't already in a recipe to that recipe's items
        print("adding all ingredients from recipe \(recipe.title) that are not already in cart to cart")
        for ingredient in ingredients {
            // check if the recipe already has the ingredient with self.contains. if not, add it with self.add
            if !contains(ingredientId: ingredient.ingredient.id, recipeId: recipe.id) {
                add(recipeIngredient: ingredient, to: recipe)
            }
        }
    }
    
    // MARK: - removal functions

    func remove(standaloneItem: GroceryIngredient) {
        // removes an ingredient from standaloneItems
        print("removing \(standaloneItem.ingredient.name) from cart")
        standaloneItems.removeAll { $0.id == standaloneItem.id }
    }

    func remove(recipe: Recipe) {
        // remove an entire recipe from the list
        print("removing recipe \(recipe.title) from cart")
        recipeItems.removeAll { $0.recipe.id == recipe.id }
    }
    
    func remove(ingredient: Ingredient, from recipe: Recipe) {
        // remove an invididual ingredient from a grocery recipe
        guard let recipeIndex = recipeItems.firstIndex(where: { $0.recipe.id == recipe.id }) else { return }
        print("removing (\(ingredient.name)) from recipe \(recipe.title)'s ingredients in cart")
        // remove item from recipe.items
        recipeItems[recipeIndex].items.removeAll { $0.ingredient.id == ingredient.id }
        
        // if recipe is now empty, remove it from the list entirely
        if recipeItems[recipeIndex].items.isEmpty {
            print("     all ingredients removed - removing recipe as well")
            recipeItems.remove(at: recipeIndex)
        }
    }
    
    func remove(ingredient: Ingredient) {
        // remove an individual ingredient in general (all instances)
        print("removing all instances of \(ingredient.name) from cart")
        
        // remove standalone item if exists (there can only be one standalone instance of an ingredient)
        if let index = standaloneItems.firstIndex(where: { $0.ingredient.id == ingredient.id }) {
            standaloneItems.remove(at: index)
        }
        
        var recipeIndicesToRemove: [Int] = [] // save indices of empty recipes to not mess up the for loop
        
        for recipeIndex in recipeItems.indices {
            if let itemIndex = recipeItems[recipeIndex].items.firstIndex(where: { $0.ingredient.id == ingredient.id }) {
                recipeItems[recipeIndex].items.remove(at: itemIndex) // remove items that were checked (only one per recipe should be possible)
            }
            // add idxs of empty recipes to list to be removed later
            if recipeItems[recipeIndex].items.isEmpty {
                recipeIndicesToRemove.append(recipeIndex)
            }
        }
        
        // remove all cleared recipes from list
        for index in recipeIndicesToRemove {
            recipeItems.remove(at: index)
        }
    }
    
    // MARK: - toggle functions
    
    func toggleExpanded(_ groceryRecipe: GroceryRecipe) {
        // expand or collapse a grocery recipe
        
        // get index of given recipe
        guard let index = recipeItems.firstIndex(where: { $0.id == groceryRecipe.id }) else { return }
        print("toggling recipe expansion \(groceryRecipe.recipe.title) in cart")
        
        // toggle isExpanded
        recipeItems[index].isExpanded.toggle()
    }
    
    func toggleChecked(_ item: GroceryIngredient) {
        // toggle checked status of grocery ingredient (for all ingredients associated with the id of the checked off ingredient)
        
        print("checking off all instances of \(item.ingredient.name) in cart")
        // there can only be one instance of a standalone ingredient - toggle isChecked for it
        if let index = standaloneItems.firstIndex(where: { $0.ingredient.id == item.ingredient.id }) {
            standaloneItems[index].isChecked.toggle()
        }
        
        // toggle isChecked for all instasnces of this ingredient across each recipe
        for recipeIndex in recipeItems.indices {
            if let itemIndex = recipeItems[recipeIndex].items.firstIndex(where: { $0.ingredient.id == item.ingredient.id }) {
                recipeItems[recipeIndex].items[itemIndex].isChecked.toggle()
            }
        }
    }
}
