//
//  AddToGroceryListSheet.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//

import SwiftUI

enum GroceryAddTab {
    case recipes, standalone
}

struct AddToGroceryListSheet: View {
    // sheet for users to add recipes or individual items to the list. has a picker for recipes and standalone items. search fields for both
    
    @Environment(GroceryListViewModel.self) private var groceryListVM
    @Environment(PantryViewModel.self) private var pantryVM // needs to determine missing ingredients
    @Environment(RecipeViewModel.self) private var recipeVM // needs to find recipes
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: GroceryAddTab = .recipes

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // picker that chooses what type of thing we're adding
                Picker("", selection: $selectedTab) {
                    Text("Recipes").tag(GroceryAddTab.recipes)
                    Text("Standalone").tag(GroceryAddTab.standalone)
                }
                .pickerStyle(.segmented)
                .padding()

                // show the selected tab
                switch selectedTab {
                case .recipes:
                    RecipesTab(onDone: { dismiss() })
                case .standalone:
                    StandaloneTab(onDone: { dismiss() })
                }
            }
            .navigationTitle("Add to List")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Recipes Tab

private struct RecipesTab: View {
    @Environment(RecipeViewModel.self) private var recipeVM // needs to query recipes
    let onDone: () -> Void
    @State private var searchQuery: String = "" // search query state
    @State private var searchTask: Task<Void, Never>? = nil // debouncing

    private var displayedRecipes: [Recipe] {
        if searchQuery.isEmpty {
            // load recipes from allview if no query
            return recipeVM.sections.flatMap(\.recipes)
        } else {
            // load results otherwise
            return recipeVM.searchResults
        }
    }

    var body: some View {
        // display all of the found recipes as rows
        List(displayedRecipes) { recipe in
            GroceryRecipeRow(recipe: recipe)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)

        .overlay { // overlay loading or error states
            if !searchQuery.isEmpty && recipeVM.isSearching {
                ProgressView()
            } else if !searchQuery.isEmpty && recipeVM.searchResults.isEmpty {
                ContentUnavailableView.search(text: searchQuery)
            } else if searchQuery.isEmpty && displayedRecipes.isEmpty {
                // if query is emtpy and there are no displayRecipess, it means that the sections havent loaded yet
                ProgressView()
            }
        }
        .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search recipes")
        .onChange(of: searchQuery) { _, newValue in
            // debouncing
            searchTask?.cancel()
            searchTask = Task {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                await recipeVM.search(query: newValue)
            }
        }
        .task {
            if recipeVM.sections.isEmpty {
                await recipeVM.loadSections()
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { onDone() }
                    .fontWeight(.semibold)
            }
        }
    }
}

// MARK: - Recipe Row (adapted from CollectionRecipeRow)

private struct GroceryRecipeRow: View {
    // row has image, title + stats, and button to add/remove from list
    
    @Environment(GroceryListViewModel.self) private var groceryListVM
    @Environment(PantryViewModel.self) private var pantryVM // needs to find which ingredients are missing
    let recipe: Recipe

    var body: some View {
        HStack(spacing: 12) {
            // image
            AsyncImage(url: recipe.imageURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // title + stats
            VStack(alignment: .leading, spacing: 6) {
                // title
                Text(recipe.title)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                
                // stats
                HStack(spacing: 8) {
                    // time to cook
                    HStack(spacing: 3) {
                        Image(systemName: "clock")
                        Text(recipe.formattedTime)
                    }
                    // servings
                    HStack(spacing: 3) {
                        Image(systemName: "person.2")
                        Text("Serves \(recipe.servings)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            let missing = pantryVM.missingIngredients(from: recipe) // missing ingredients
            let allAdded = groceryListVM.allIngredientsInCart(missing, recipeId: recipe.id) // check if missing ingredients are in cart
            
            // remove button if all items added, else add button
            allAdded
                ? Button {
                    groceryListVM.remove(recipe: recipe)
                } label: {
                    Image(systemName: "cart.badge.minus")
                }
                .foregroundStyle(.red)
                : Button {
                    groceryListVM.addAll(recipeIngredients: missing, to: recipe)
                } label: {
                    Image(systemName: "cart.badge.plus")
                }
                .foregroundStyle(.primary)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }
}

// MARK: - Standalone Tab

private struct StandaloneTab: View {
    // view to add standalone items. users tap the item, then add the qty
    
    @Environment(GroceryListViewModel.self) private var groceryListVM
    let onDone: () -> Void

    @State private var searchQuery: String = ""
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var selectedIngredient: Ingredient? = nil
    @State private var amount: String = ""

    var body: some View {
        Group {
            if let ingredient = selectedIngredient {
                // if something selected, ask user to enter deets
                detailView(for: ingredient)
            } else {
                // if nothing selected, show search
                searchView
            }
        }
        .navigationTitle(selectedIngredient == nil ? "Standalone" : selectedIngredient!.name.capitalized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if selectedIngredient != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") {
                        selectedIngredient = nil
                        amount = ""
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { commitAdd() }
                        .fontWeight(.semibold)
                        .disabled(amount.isEmpty || Double(amount) == nil)
                }
            } else {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onDone() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Search View

    private var searchView: some View {
        // display results for ingredient search, or errors/loading state
        
        List {
            if searchQuery.isEmpty {
                ContentUnavailableView(
                    "Search for an ingredient",
                    systemImage: "magnifyingglass",
                    description: Text("Type an ingredient name above to get started.")
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else if groceryListVM.isSearchingIngredients {
                // loading if currently searching
                ProgressView("Finding ingredients...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listRowSeparator(.hidden)
            } else if groceryListVM.ingredientSearchError {
                // if error, display
                ContentUnavailableView(
                    "Connection Error",
                    systemImage: "wifi.exclamationmark",
                    description: Text("Check your connection and try again.")
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else if groceryListVM.ingredientSearchResults.isEmpty {
                // if empty but no error, show search unavailable
                ContentUnavailableView.search(text: searchQuery)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            } else {
                // show all search results
                ForEach(groceryListVM.ingredientSearchResults) { ingredient in
                    Button { selectedIngredient = ingredient } label: {
                        IngredientResultRow(ingredient: ingredient)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search ingredients")
        .onChange(of: searchQuery) { _, newValue in
            // debouncing
            searchTask?.cancel()
            guard !newValue.isEmpty else {
                groceryListVM.ingredientSearchResults = []
                return
            }
            searchTask = Task {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                await groceryListVM.searchIngredients(query: newValue)
            }
        }
    }

    // MARK: - Detail View

    private func detailView(for ingredient: Ingredient) -> some View {
        // form for users to input quanityt of ingredient
        
        Form {
            Section {
                HStack(spacing: 14) {
                    AsyncImage(url: ingredient.imageURL(size: .medium)) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        Color(.systemGray5)
                    }
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                    Text(ingredient.name.capitalized)
                        .font(.headline)
                }
                .padding(.vertical, 4)
            }

            Section("Quantity") {
                HStack {
                    Text("Amount")
                    Spacer()
                    TextField("e.g. 2", text: $amount)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 100)
                    Text("oz")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Helpers

    private func commitAdd() {
        // after user inputs, they control when the item is added
        
        guard let ingredient = selectedIngredient,
              let parsedAmount = Double(amount) else { return }
        groceryListVM.add(
            standaloneItem: ingredient,
            amount: parsedAmount,
            unit: "ounces",
            unitShort: "oz"
        )
        onDone()
    }
}

// MARK: - Ingredient Result Row

private struct IngredientResultRow: View {
    // ingredient row is an image, name + aisle, and an arrow
    
    let ingredient: Ingredient

    var body: some View {
        HStack(spacing: 12) {
            // image
            AsyncImage(url: ingredient.imageURL()) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // name + aisle
            VStack(alignment: .leading, spacing: 2) {
                // name
                Text(ingredient.name.capitalized)
                    .font(.body)
                    .foregroundStyle(.primary)
                // aisle
                if let aisle = ingredient.aisle {
                    Text(aisle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
            
            // arrow
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    AddToGroceryListSheet()
        .environment(GroceryListViewModel())
        .environment(PantryViewModel())
        .environment(RecipeViewModel())
}
