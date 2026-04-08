//
//  GroceryRecipe.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

struct GroceryRecipe: Identifiable, Codable {
    // a grocery recipe represents one of the recipes in the grocery list
    
    var id: UUID = UUID()
    let recipe: Recipe // recipe object associated with the entry
    var items: [GroceryIngredient] // list of ingredients associated with the recipe
    var isExpanded: Bool = false // users can expand/collapse grocery recipes to display and edit their individual ingredients 
}
