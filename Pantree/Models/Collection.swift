//
//  Collection.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

struct Collection: Identifiable, Hashable, Codable {
    // a collection item represents one of the user-generated recipe collections
    var id: UUID = UUID()
    var name: String // user inputted name for collection
    var recipes: [Recipe] // user added recipes in collection
}
