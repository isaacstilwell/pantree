//
//  Recipe.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

// MARK: - Spoonacular Decoding Types

struct SpoonacularRecipe: Codable {
    let id: Int // spoonacular recipe id
    let title: String // name of the recipe
    let image: String // full url for the image
    let readyInMinutes: Int // number of minutes to cook
    let servings: Int // number of servings made
    let sourceUrl: String // original url of the recipe
    
    // tags for filtering
    let vegetarian: Bool
    let vegan: Bool
    let glutenFree: Bool
    let dairyFree: Bool
    let veryHealthy: Bool
    let cheap: Bool
    
    let extendedIngredients: [SpoonacularIngredient] // ingredients list
    let analyzedInstructions: [SpoonacularInstructionBlock] // step by step instructions (for some reason this is an array in the api, but i dont relly know why)
    let instructions: String? // string of all instructions to be used as backup when no analyzedInstructions
    let dishTypes: [String] // more tags for filtering (breakfast, etc.)
}

// instructions have names and steps.
struct SpoonacularInstructionBlock: Codable {
    let name: String
    let steps: [SpoonacularStep]
}

// each step has its number, the instructions, and the associated ingredients
struct SpoonacularStep: Codable {
    let number: Int
    let step: String
    let ingredients: [SpoonacularStepIngredient]
}

// a step ingredient is a reduced format of a normal ingredient
struct SpoonacularStepIngredient: Codable {
    let id: Int
    let name: String
    let image: String // sometimes a full url, other times a local filename (nice api lol)
}

// MARK: - App Model

// tags to filter recipe by
struct Tags: Hashable, Codable {
    let isVegetarian: Bool
    let isVegan: Bool
    let isGlutenFree: Bool
    let isDairyFree: Bool
    let isHealthy: Bool
    let isCheap: Bool
}

// each instruction gets an index, the instruction text, and the ingredients associated with the instruction
struct InstructionStep: Hashable, Codable {
    let number: Int
    let text: String
    let ingredients: [RecipeIngredient]
}

struct Recipe: Identifiable, Hashable, Codable {
    // forward facing recipe object that users interact with on recipe browser, collection view, and recipe view
    
    let id: Int // spoonacular id
    let title: String // name of recipe
    let imageURL: URL? // image of recipe (full url)
    let readyInMinutes: Int // how long it takes to cook it
    let servings: Int // number of servings produced
    let sourceURL: URL? // original url of recipe
    let ingredients: [RecipeIngredient] // list of ingredients
    let steps: [InstructionStep] // list of steps
    let plainInstructions: String? // fallback instruction string (shouldn't be needed often)
    let dishTypes: [String] // string tags
    let tags: Tags // boolean tags
    
    var formattedTime: String {
        // some recipes take many hours. instead of displaying "5000" min, we want to display the hours
        if self.readyInMinutes < 60 {
            // if recipe takes less than an hour, return the minutes
            return "\(self.readyInMinutes) min"
        } else {
            // if recipe takes longer than an hour, return the hours
            let hours = Double(self.readyInMinutes) / 60.0 // convert mins to hours
            // if whole number, remove decimal entirely. otherwise, return 2 sig figs
            let formatted = hours.truncatingRemainder(dividingBy: 1) == 0
                ? String(Int(hours))
                : String(format: "%.2g", hours)
            
            return "\(formatted) hr"
        }
    }
}

// MARK: - Conversions

extension Recipe {
    init(from spoonacular: SpoonacularRecipe) {
        // create a mapping of ids to RecipeIngredients for steps and ingredients fields
        let ingredientMap: [Int: RecipeIngredient] = Dictionary(
            // map each ingredient to a tuple of id - RecipeIngredient object
            spoonacular.extendedIngredients.map { si in
                (si.id, RecipeIngredient(
                    ingredient: Ingredient(id: si.id, name: si.name, image: si.image, aisle: si.aisle),
                    amount: si.amount ?? 0,
                    unit: si.unit ?? "",
                    unitShort: si.unitShort ?? ""
                ))
            },
            uniquingKeysWith: { existing, new in
                RecipeIngredient(
                    ingredient: existing.ingredient,
                    amount: existing.amount + new.amount,
                    unit: existing.unit,
                    unitShort: existing.unitShort
                ) // if ingredients already exist, just add them together to avoid conflicts (weird that this is even possible with this api, but it happened)
            }
        )
        
        self.id = spoonacular.id
        self.title = spoonacular.title
        self.imageURL = URL(string: spoonacular.image) // convert string to url here (recipe image guaranteed to be a full url)
        self.readyInMinutes = spoonacular.readyInMinutes
        self.servings = spoonacular.servings
        self.sourceURL = URL(string: spoonacular.sourceUrl) // convert recipe url string to real url
        self.ingredients = Array(ingredientMap.values) // all of our ingredients are the values of the hashmap
        self.steps = spoonacular.analyzedInstructions
            .flatMap { $0.steps } // all steps are present in analyzedInstructions[0]. we flatmap instead of doing $0.steps[0] in case analyzedInstructions is empty.
            // map each step to an InstructionStep. use compactMap to avoid nils
            .map { InstructionStep(number: $0.number, text: $0.step, ingredients: $0.ingredients.compactMap{ ingredientMap[$0.id] }) }
        self.plainInstructions = spoonacular.instructions
        self.dishTypes = spoonacular.dishTypes
        
        // generate tags from various attributes of SpoonacularRecipe
        self.tags = Tags(
            isVegetarian: spoonacular.vegetarian,
            isVegan: spoonacular.vegan,
            isGlutenFree: spoonacular.glutenFree,
            isDairyFree: spoonacular.dairyFree,
            isHealthy: spoonacular.veryHealthy,
            isCheap: spoonacular.cheap
        )
    }
}

