//
//  AddToPantrySheet.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//

import SwiftUI

struct AddToPantrySheet: View {
    @Environment(PantryViewModel.self) private var pantryViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var searchQuery: String = ""
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var selectedIngredient: Ingredient? = nil
    @State private var amount: String = ""

    var body: some View {
        NavigationStack {
            Group {
                if let ingredient = selectedIngredient {
                    // if user selects an ingredient, display the detail form for the ingredient
                    detailView(for: ingredient)
                } else {
                    // otherwise, display the regular search
                    searchView
                }
            }
            .navigationTitle(selectedIngredient == nil ? "Add to Pantry" : selectedIngredient!.name.capitalized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // for the second detail state, have a back button
                    if selectedIngredient != nil {
                        Button("Back") {
                            // reset state
                            selectedIngredient = nil
                            amount = ""
                        }
                    } else {
                        // for the first sheet, a cancel button
                        Button("Cancel") { dismiss() }
                    }
                }
                if selectedIngredient != nil {
                    // confirm button if in the detail state
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") { commitAdd() }
                            .fontWeight(.semibold)
                            // can't confirm if they don't input a valid amount
                            .disabled(amount.isEmpty || Double(amount) == nil)
                    }
                }
            }
        }
    }

    // MARK: - Search View

    private var searchView: some View {
        // normal search view for users to find items to add
        List {
            if searchQuery.isEmpty {
                // to search for ingredients, there needs to be a query. prompt user to input a query
                ContentUnavailableView(
                    "Search for an ingredient",
                    systemImage: "magnifyingglass",
                    description: Text("Type an ingredient name above to get started.")
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else if pantryViewModel.isSearchingIngredients {
                // show progressview during search
                ProgressView("Finding ingredients...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listRowSeparator(.hidden)
            } else if pantryViewModel.ingredientSearchError {
                // show error if failure
                ContentUnavailableView(
                    "Connection Error",
                    systemImage: "wifi.exclamationmark",
                    description: Text("Check your connection and try again.")
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else if pantryViewModel.ingredientSearchResults.isEmpty {
                // show no results if empty with no error
                ContentUnavailableView.search(text: searchQuery)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            } else {
                // show results otherwise
                ForEach(pantryViewModel.ingredientSearchResults) { ingredient in
                    Button { selectedIngredient = ingredient } label: {
                        IngredientResultRow(ingredient: ingredient)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
        // searchbar
        .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search ingredients")
        .onChange(of: searchQuery) { _, newValue in
            // same debouncing as before
            searchTask?.cancel()
            guard !newValue.isEmpty else {
                // if empty query, reset results
                pantryViewModel.ingredientSearchResults = []
                return
            }
            searchTask = Task {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                await pantryViewModel.searchIngredients(query: newValue)
            }
        }
    }

    // MARK: - Detail View

    private func detailView(for ingredient: Ingredient) -> some View {
        // form for user to input the quantity of the ingredient
        Form {
            Section {
                // image + name of ingredient
                HStack(spacing: 14) {
                    // image
                    AsyncImage(url: ingredient.imageURL(size: .medium)) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        Color(.systemGray5)
                    }
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    // name
                    Text(ingredient.name.capitalized)
                        .font(.headline)
                }
                .padding(.vertical, 4)
            }

            // user input for quantity
            Section("Quantity") {
                HStack {
                    Text("Amount")
                    Spacer()
                    // user input field
                    TextField("e.g. 2", text: $amount)
                        .keyboardType(.decimalPad) // nums only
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
        // since there's a user input, we want to manually update when the click the button
        
        guard let ingredient = selectedIngredient,
              let parsedAmount = Double(amount) else { return }

        // add ingredient of amount to pantry
        pantryViewModel.add(
            ingredient: ingredient,
            amount: parsedAmount,
            unit: "ounces",
            unitShort: "oz",
            category: PantryCategory.inferred(from: ingredient.aisle)
        )
        dismiss()
    }
}

// MARK: - Result Row

private struct IngredientResultRow: View {
    // ingredient row is an image, then a title and aisle, then an arrow at the end
    let ingredient: Ingredient
    
    var body: some View {
        HStack(spacing: 12) {
            // image of ingredient
            AsyncImage(url: ingredient.imageURL()) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // name and aisle
            VStack(alignment: .leading, spacing: 2) {
                Text(ingredient.name.capitalized)
                    .font(.body)
                    .foregroundStyle(.primary)
                if let aisle = ingredient.aisle {
                    Text(aisle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
            
            // right aligned arrow
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
