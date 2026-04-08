//
//  RecipeService.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

enum RecipeServiceError: Error {
    case badResponse(statusCode: Int)
    case invalidURL
}

enum RecipeSortOption: String {
    // different options to sort by when searching ingredients in spoonacular. used for populating the recipes in AllView
    
    case popularity
    case healthiness
    case time
    case calories
    case price
    case random
}

class RecipeService {
    private let apiKey = Bundle.main.infoDictionary?["SPOONACULAR_API_KEY"] as? String ?? ""
    private let baseURL = "https://api.spoonacular.com"

    func searchRecipes(query: String, page: Int = 0, sortBy: RecipeSortOption = .popularity) async throws -> [Recipe] {
        // build the url with query params
        var components = URLComponents(string: "\(baseURL)/recipes/complexSearch")!
        components.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "instructionsRequired", value: "true"), // exclude recipes without instructions from results
            URLQueryItem(name: "addRecipeInformation", value: "true"), // add information about recipes to results
            URLQueryItem(name: "addRecipeInstructions", value: "true"), // add instructions for recipe
            URLQueryItem(name: "fillIngredients", value: "true"), // add information about the ingredients and whether they are used or missing in relation to the query
            URLQueryItem(name: "sort", value: sortBy.rawValue), // sorting preference (enum)
            URLQueryItem(name: "number", value: "10"), // 10 results is enough for this endpoint
            URLQueryItem(name: "offset", value: String(page * 10)) // (currently unused) there can be an offset if we're doing a scrolling query
        ]

        // in theory, this is how we'd call this request. for the purposes of this assignment, i'm using mocked data because this api is expensive and i need to save credits for api calls that i cannot mock
//        let (data, response) = try await URLSession.shared.data(from: components.url!)
//        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
//            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
//            throw RecipeServiceError.badResponse(statusCode: code)
//        }
        
        // mock data based on the sorting option (i mocked three sorted results)
        let data: Data
        switch sortBy {
        case .popularity:
            print("mocking \(baseURL)/recipes/complexSearch data from recipePopularitySearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "recipePopularitySearch", withExtension: "json")!)
            break
        case .healthiness:
            print("mocking \(baseURL)/recipes/complexSearch data from recipeHealthySearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "recipeHealthySearch", withExtension: "json")!)
            break
        default:
            print("mocking \(baseURL)/recipes/complexSearch data from recipeRandomSearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "recipeRandomSearch", withExtension: "json")!)
        }
    
        // decode the results from json to SpoonacularRecipeSearch obj
        let recipes = try JSONDecoder().decode(SpoonacularRecipeSearch.self, from: data)
        // note: the data is very verbose. i log the count instead of the full data. you can view the data in one of the json files.
        print("RecipeService - searchRecipes: found \(recipes.results.count) recipes")
        
        // map the results to forward facing recipe objects
        return recipes.results.map { Recipe(from: $0) }
    }
    
    func convertAmount(_ amount: Double, from: String, to: String, ingredientName: String) async throws -> Double {
        // build the url with query params
        var components = URLComponents(string: "\(baseURL)/recipes/convert")!
        components.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey),
            URLQueryItem(name: "ingredientName", value: ingredientName),
            URLQueryItem(name: "sourceAmount", value: "\(amount)"),
            URLQueryItem(name: "sourceUnit", value: from),
            URLQueryItem(name: "targetUnit", value: to)
        ]
        
        // call api and try to extract the result
        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            // if call fails, throw an error
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw RecipeServiceError.badResponse(statusCode: code)
        }
        
        // if successs, convert json into SpoonacularConversion obj
        let conversion = try JSONDecoder().decode(SpoonacularConversion.self, from: data)
        print("RecipeService - convertAmount: results \(conversion)")
        
        // return just the result we're looking for
        return conversion.targetAmount
    }
    
    func searchIngredients(query: String, page: Int = 0) async throws -> [Ingredient] {
        // build the url with query params
        var components = URLComponents(string: "\(baseURL)/food/ingredients/search")!
        components.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "number", value: "10"),
            URLQueryItem(name: "offset", value: String(page * 10))
        ]

//        let (data, response) = try await URLSession.shared.data(from: components.url!)
//        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
//            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
//            throw RecipeServiceError.badResponse(statusCode: code)
//        }
        
        // mock the data based on the query (i have queries for "a" and "e" and "fruit")
        let data: Data
        switch query {
        case "a", "A":
            print("mocking \(baseURL)/food/ingredients/search data from ingredientASearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "ingredientASearch", withExtension: "json")!)
            break
        case "e", "E":
            print("mocking \(baseURL)/food/ingredients/search data from ingredientESearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "ingredientESearch", withExtension: "json")!)
            break
        default:
            print("mocking \(baseURL)/food/ingredients/search data from ingredientFruitSearch.json")
            data = try! Data(contentsOf: Bundle.main.url(forResource: "ingredientFruitSearch", withExtension: "json")!)
        }
        
        // convert json response into SpoonacularIngredientSearch object
        let ingredients = try JSONDecoder().decode(SpoonacularIngredientSearch.self, from: data)
        print("RecipeService - searchIngredients: got \(ingredients.results.count) results from ingredient search")
        
        // map results to forward facing ingredient objects
        return ingredients.results.map { Ingredient(from: $0) }
    }
    
    func searchRecipes(ingredients: [Ingredient]) async throws -> [SpoonacularRecipeFromIngredients] {
        // build the url with query params
        var components = URLComponents(string: "\(baseURL)/recipes/findByIngredients")!
        components.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey),
            URLQueryItem(name: "ingredients", value: ingredients.map({ $0.name }).joined(separator: ",")),
            URLQueryItem(name: "number", value: "30"),
            URLQueryItem(name: "ranking", value: "1") // turns out that maximizing used ingredients (1) is better than minimizing unused ingredients (2) because of the way the fuzzy search works
        ]
        
        print("RecipeService - searchIngredients: calling api at \(baseURL)/recipes/findByIngredients")
        
        // call api
        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            // if bad response, throw an error
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw RecipeServiceError.badResponse(statusCode: code)
        }
        
        // convert json response to SpoonacularRecipeFromIngredients objects
        var recipes = try JSONDecoder().decode([SpoonacularRecipeFromIngredients].self, from: data)
        
        // this api can find false positives (i.e. parmesean cheese can resolve to goat cheese, etc.). we want to correct this
        
        // map the query ingredients to their ids
        let idMap = ingredients.map { $0.id }
        
        // iterate through found recipes and find false positives, then correct missedIngredientCount
        recipes = recipes.map { recipe in
            var copyRecipe = recipe // make a modifiable version of the recipe
            // filter recipe's usedIngredients array to find ingredients that aren't in our original query
            let falsePositives = recipe.usedIngredients.filter { !idMap.contains($0.id) }
            if !falsePositives.isEmpty { print("found \(falsePositives.count) false positives")}
            
            // ingrement missedIngredientAccount in modifiable verison
            copyRecipe.missedIngredientCount += falsePositives.count
            return copyRecipe
        }
        
        print("RecipeService - searchIngredients: found \(recipes.count) recipes from \(ingredients.count) ingredients")
        
        // filter recipes to under 5 missing ingredients. since results can be different after false positives, also re-sort
        let filtered = recipes.filter { $0.missedIngredientCount < 5 }.sorted(by: { $0.missedIngredientCount < $1.missedIngredientCount })
        
        print("RecipeService searchRecipes: found \(filtered.count) recipes with less than 5 missing ingredients")

        return filtered
    }
    
    func getRecipe(id: Int) async throws -> Recipe {
        // build the url with query params
        var components = URLComponents(string: "\(baseURL)/recipes/\(id)/information")!
        components.queryItems = [
            URLQueryItem(name: "apiKey", value: apiKey),
        ]
        
        print("RecipeService - getRecipe: calling api at \(baseURL)/recipes/\(id)/information")
        // call api
        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            // if bad response, throw error
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw RecipeServiceError.badResponse(statusCode: code)
        }
        
        // convert json to SpoonacularRecipe
        let spoonacularRecipe = try JSONDecoder().decode(SpoonacularRecipe.self, from: data)
        print("RecipeService - getRecipe: found \(spoonacularRecipe)")
        
        // convert to forward facing recipes
        return Recipe(from: spoonacularRecipe)
    }
}
