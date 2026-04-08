//
//  SpoonacularIngredientSearch.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/6/26.
//

struct SpoonacularIngredientSearch: Codable {
    // object representing spoonacular response to searching ingredients from a query
    
    let results: [SpoonacularIngredient] // list of possible ingredients
    let offset: Int // page offset (if we sent an offset, it sends it back)
    let number: Int // number of results
    let totalResults: Int // total results for that query (we see number / totalNumber) in the results array
}
