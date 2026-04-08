//
//  Ingredient.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

struct SpoonacularIngredient: Codable {
    // the ingredient object returned from spoonacular
    let id: Int // spoonacular item id
    let name: String // name associated with ingredient id in db
    let image: String? // image name (not full path)
    let amount: Double? // amount of this ingredient requsted in api call
    let unit: String? // unit of this ingredient requested in api call
    let unitShort: String? // shorthand unit
    let aisle: String? // aisle the ingredient can be found in
}

// MARK: - App Model

enum IngredientImageSize: String {
    // size of ingredient (spoonacular stores different sized images on their server)
    case small = "100x100"
    case medium = "250x250"
    case large = "500x500"
}

struct Ingredient: Identifiable, Hashable, Codable {
    // forward facing ingredient object used in the views
    let id: Int
    let name: String // ingredient name
    let image: String? // image name (not a url)
    let aisle: String? // grocery store aisle that the ingredient would be found in

    func imageURL(size: IngredientImageSize = .small) -> URL? {
        // computed property that gives us the imageURL for the ingredient. defaults to 100x100.
        guard let image else { return nil }
        return URL(string: "https://img.spoonacular.com/ingredients_\(size.rawValue)/\(image)")
    }
}

extension Ingredient {
    // helper/initialization function to reduce conversion overhead in various endpoints that have ingredient results
    init(from: SpoonacularIngredient) {
        self.id = from.id
        self.name = from.name
        self.image = from.image
        self.aisle = from.aisle
    }
}

