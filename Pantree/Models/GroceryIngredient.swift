//
//  GroceryItem.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation


struct GroceryIngredient: Identifiable, Codable {
    // a grocery ingredient represents an ingredient in the grocery list.
    var id: UUID = UUID()
    let ingredient: Ingredient // the actual food object associated with this list entry
    var amount: Double // quantity to shop for
    let unit: String // units of quantity to shop for
    let unitShort: String // abbreviation of
    var isChecked: Bool = false // whether or not the user checked it off (shopping mode)
}
