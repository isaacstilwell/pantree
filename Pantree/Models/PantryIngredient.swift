//
//  PantryItem.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

struct PantryIngredient: Identifiable, Codable {
    // a pantry ingredient represents an ingredient in the pantry.
    
    var id: UUID = UUID()
    let ingredient: Ingredient // ingredient associated with the pantry entry
    var amount: Double // number of ingredient
    var unit: String // unit of amount
    var unitShort: String // abbreviated unit
    var category: PantryCategory // category this ingredient belongs in
}
