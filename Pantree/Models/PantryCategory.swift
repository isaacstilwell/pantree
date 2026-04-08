//
//  PantryCategory.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

enum PantryCategory: String, CaseIterable, Identifiable, Codable {
    // three main pantry categories + uncategorized. forward facing in PantryView.
    
    case fridge = "Fridge"
    case freezer = "Freezer"
    case dryGoods = "Dry Goods"
    case uncategorized = "Uncategorized"

    var id: String { rawValue } // needs to be identifiable, so just use the string as the id

    var icon: String {
        // computed property that gives us an emoji based on the category
        switch self {
        case .fridge: return "thermometer.snowflake"
        case .freezer: return "snowflake"
        case .dryGoods: return "bag.fill"
        case .uncategorized: return "questionmark.folder.fill"
        }
    }
    
    static func inferred(from aisle: String?) -> PantryCategory {
        // infer category from aisle provided by spoonacular. (hardcoded)
        guard let aisle = aisle?.lowercased() else { return .uncategorized } // if no aisle, it's uncategorized
        
        // categorize common fridge sections as fridge items
        if aisle.contains("produce") || aisle.contains("dairy") || aisle.contains("meat") ||
           aisle.contains("seafood") || aisle.contains("deli") || aisle.contains("bakery") {
            return .fridge
        }
        // the freezer section items go in the freezer
        if aisle.contains("frozen") {
            return .freezer
        }
        // common dry items go into dry goods
        if aisle.contains("pasta") || aisle.contains("rice") || aisle.contains("oil") ||
           aisle.contains("spice") || aisle.contains("baking") || aisle.contains("canned") ||
           aisle.contains("cereal") || aisle.contains("ethnic") || aisle.contains("condiment") {
            return .dryGoods
        }
        // unmatched aisles go in uncategorized.
        return .uncategorized
    }
}
