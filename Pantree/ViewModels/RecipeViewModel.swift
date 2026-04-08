//
//  RecipeViewModel.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import Foundation

@Observable
class RecipeViewModel {
    private let service = RecipeService()
    
    // sections shown on the home screen
    var sections: [(title: String, recipes: [Recipe])] = []
    
    // search results (used in AllView to display search results)
    var searchResults: [Recipe] = []
    
    // loading state
    var isLoadingSections: Bool = false
    var isSearching: Bool = false
    var error: String? = nil
    
    // list of user-created collections
    var collections: [Collection] = [] {
        // write to collections.json on update
        didSet {
            print("writing collections to collections.json")
            PersistenceManager.save(collections, to: "collections")
        }
    }
    
    init() {
        // try to load from collections.json
        self.collections = PersistenceManager.load([Collection].self, from: "collections") ?? []
    }
    
    func loadSections() async {
        // load the sections shown in AllView (data is mocked currently)
        
        isLoadingSections = true // set loading state to true
        error = nil // reset error state
        do {
            // get popular, random, and healthy recipes
            async let popular = service.searchRecipes(query: "", sortBy: .popularity)
            async let random = service.searchRecipes(query: "", sortBy: .random)
            async let healthy = service.searchRecipes(query: "", sortBy: .healthiness)
            sections = [
                ("Popular Right Now", try await popular),
                ("Recommeneded", try await random), // recommendation algorithms are overrated anyways
                ("Healthy Picks", try await healthy),
            ]
        } catch {
            // if any errors encountered (shouldn't be possible with mocked data), update error state
            print("An error occurred while loading the recipe sections \(error)")
            self.error = "Failed to load recipes."
        }
        print("done loading sections \(sections.count) loaded")
        // done loading, reset isLoadingSections
        isLoadingSections = false
    }
    
    func search(query: String) async {
        // search for recipes (used for when users click the search button) in AllView
        
        // if query is emtpy, escape
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        isSearching = true // set searching state to true
        error = nil // reset error state
        do {
            // search for query (default sort by popularity)
            searchResults = try await service.searchRecipes(query: query)
            print("got \(searchResults.count) results for search \(query)")
        } catch {
            // if any errors encountered, update error state
            print("search failed with error \(error)")
            self.error = "Search failed."
        }
        
        // done searching, reset isSearching
        isSearching = false
    }
    
    // MARK: - collection methods
    
    func addRecipe(_ recipe: Recipe, to collectionID: UUID) {
        // add a recipe to the collection with the given id if that recipe isn't already in the collection
        
        // escape if collection doesnt exist
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        
        // escape if recipe already in collection
        guard !collections[index].recipes.contains(where: { $0.id == recipe.id }) else { return }
        
        print("adding \(recipe.title) to collection")
        // add recipe to collection
        collections[index].recipes.append(recipe)
    }

    func removeRecipe(_ recipe: Recipe, from collectionID: UUID) {
        // remove a recipe from the collection with the given id
        
        // escape if collection doesnt exist
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        print("removing \(recipe.title) from collection")
        
        // remove all instances of recipe from the collection (automatically doesn't do anything if recipe isn't there)
        collections[index].recipes.removeAll { $0.id == recipe.id }
    }
    
    func newCollection(name: String) {
        // create a new collection with name string (used for user generation)
        
        print("creating new collection of name \(name)")
        // create new Collection obj
        let newCollection = Collection(name: name, recipes: [])
        // add newCollection to self.collections
        collections.append(newCollection)
    }
}
