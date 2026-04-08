//
//  SpoonacularRecipeSearch.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/6/26.
//

struct SpoonacularRecipeSearch: Codable {
    // object representing recipes found from a text/query search
    
    let results: [SpoonacularRecipe] // recipes found
    let offset: Int // page offset
    let number: Int // number of results in results
    let totalResults: Int // number of results found for query overall
}

