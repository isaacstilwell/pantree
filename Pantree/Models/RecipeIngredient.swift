//
//  RecipeIngredient.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

struct RecipeIngredient: Identifiable, Hashable, Codable {
    // represents an ingredient inside a recipe
    
    var id: UUID = UUID()
    let ingredient: Ingredient // ingredient associated with this RecipeIngredient
    let amount: Double // quantity of ingredient used
    let unit: String // units of ingredient
    let unitShort: String // abbreviated units
}
