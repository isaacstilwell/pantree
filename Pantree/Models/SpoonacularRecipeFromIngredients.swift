//
//  SpoonacularRecipeFromIngredients.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//

struct SpoonacularRecipeFromIngredients: Codable {
    // spoonacular recipe response to searching recipes from a list of ingredients (different from a normal recipe response)
    
    let id: Int // id of recipe
    let title: String // name of recipe
    let image: String? // image the recipe uses (full url)
    let usedIngredientCount: Int // number of ingredients used of the ingredients in the query
    var missedIngredientCount: Int // number of ingredients missing from the query that are needed by the recipe
    let missedIngredients: [SpoonacularIngredient] // array of missed ingredients (assoc. with missedIngredientCount)
    let usedIngredients: [SpoonacularIngredient] // array of used ingredients (assoc. with usedIngredientCount)
}
