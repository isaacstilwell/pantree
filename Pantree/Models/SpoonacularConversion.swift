//
//  SpoonacularConversion.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/6/26.
//

struct SpoonacularConversion: Codable {
    // object representing spoonacular response from conversion api
    
    let sourceAmount: Double // amount we're converting
    let sourceUnit: String // unit we're converting from
    let targetAmount: Double // converted amount
    let targetUnit: String // unit we're converting to
    let answer: String // api returns a justification/string version of the conversion
}
