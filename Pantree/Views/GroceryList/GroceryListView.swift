//
//  GroceryListView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct GroceryListView: View {
    // tutorial state storage
    @AppStorage("seenListTutorial") private var hasSeenListTutorial: Bool = false
    
    @Environment(GroceryListViewModel.self) private var groceryListViewModel
    @State private var isEditing: Bool = false // editing state
    @State private var standaloneExpanded: Bool = true // standalone ingredient list collapse/expand state
    @State private var recipesExpanded: Bool = true // recipes list collapse/expand state
    @State private var showAddToList: Bool = false // addToGroceryListSheet state
    @State private var showTutorial: Bool = false // tutorial state

    var body: some View {
        NavigationStack {
            List {
                // check if lists are empty and display sections
                if !groceryListViewModel.standaloneItems.isEmpty {
                    standaloneSection
                }
                if !groceryListViewModel.recipeItems.isEmpty {
                    recipesSection
                }
            }
            .listStyle(.plain)
            .toolbarBackground(.yellow, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("My List")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.light, for: .navigationBar)
             
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // + button
                    Button {
                        // show the add to list sheet
                        showAddToList = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .foregroundStyle(.primary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // edit button
                    Button(isEditing ? "Done" : "Edit") {
                        isEditing.toggle()
                    }
                    .foregroundStyle(.primary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // start trip button
                    Button {
                        // shopping mode for vm is true
                        groceryListViewModel.isShoppingMode = true
                    } label: {
                        Text("Start Trip")
                            .bold()
                    }
                    .foregroundStyle(.primary)
                }
            }
            .environment(\.editMode, .constant(isEditing ? .active : .inactive))
            
            // shopping mode is a popup, but it's fullscreen
            .fullScreenCover(isPresented: Binding(
                get: { groceryListViewModel.isShoppingMode },
                set: { groceryListViewModel.isShoppingMode = $0 }
            )) {
                ShoppingModeView()
            }
            
            .sheet(isPresented: $showAddToList) {
                AddToGroceryListSheet()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            
            // tutorial
            .alert("Welcome to your grocery list!", isPresented: $showTutorial, actions: {
                Button("Dismiss") { showTutorial.toggle() }
            }, message: {
                Text("Click the '+' button to add standalone ingredients or recipes, or click 'Start Trip' to start shopping")
            })
            
            // tutorial only displays once
            .onAppear {
                if !hasSeenListTutorial {
                    showTutorial = true
                    hasSeenListTutorial = true
                }
            }
        }
    }
    
    // MARK: - Standalone Section
    @ViewBuilder
    private var standaloneSection: some View {
        CollapsibleSectionHeader(title: "Standalone", isExpanded: $standaloneExpanded)
            .listRowSeparator(.hidden)

        if standaloneExpanded {
            ForEach(groceryListViewModel.standaloneItems) { item in
                GroceryIngredientRow(item: item)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            groceryListViewModel.remove(standaloneItem: item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            .onDelete { indexSet in
                indexSet.forEach { groceryListViewModel.remove(standaloneItem: groceryListViewModel.standaloneItems[$0]) }
            }
        }
    }
    
    // MARK: - Recipes Section
    @ViewBuilder
    private var recipesSection: some View {
        CollapsibleSectionHeader(title: "Recipes", isExpanded: $recipesExpanded)
            .listRowSeparator(.hidden)

        if recipesExpanded {
            ForEach(groceryListViewModel.recipeItems) { groceryRecipe in
                GroceryRecipeRow(groceryRecipe: groceryRecipe)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            groceryListViewModel.remove(recipe: groceryRecipe.recipe)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }

                if groceryRecipe.isExpanded {
                    // items inside the recipe are just groceryIngredeintRows too
                    ForEach(groceryRecipe.items) { item in
                        GroceryIngredientRow(item: item)
                            .padding(.leading, 24)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    groceryListViewModel.remove(ingredient: item.ingredient, from: groceryRecipe.recipe)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                    // individual item delete
                    .onDelete { indexSet in
                        indexSet.forEach { groceryListViewModel.remove(ingredient: groceryRecipe.items[$0].ingredient, from: groceryRecipe.recipe) }
                    }
                }
            }
            .onDelete { indexSet in
                // full recipe delete
                indexSet.forEach { groceryListViewModel.remove(recipe: groceryListViewModel.recipeItems[$0].recipe) }
            }
        }
    }
}



// MARK: - Collapsible Section Header

private struct CollapsibleSectionHeader: View {
    // button/header to show or hide the ingredients/recipes inside a section
    
    let title: String
    @Binding var isExpanded: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        } label: {
            HStack {
                Text(title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                Spacer()
                // expanded state icon
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Ingredient Row

private struct GroceryIngredientRow: View {
    // image of the ingredient followed by name and amount
    
    let item: GroceryIngredient

    var body: some View {
        //image
        HStack(spacing: 12) {
            AsyncImage(url: item.ingredient.imageURL()) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Color(.systemGray5)
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            // title
            Text(item.ingredient.name)
                .font(.body)

            Spacer()
            // qty of ingredient
            Text(formattedAmount)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    var formattedAmount: String {
        // qty of ingredient formatted as either a whole number or a single decimal place number
        
        let formatted = item.amount.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(item.amount))
            : String(format: "%.1f", item.amount)
        return item.unitShort.isEmpty ? formatted : "\(formatted) \(item.unitShort)"
    }
}

// MARK: - Recipe Row

private struct GroceryRecipeRow: View {
    // image of recipe followed by name + # items to shop for and the expand/collapse icon
    
    @Environment(GroceryListViewModel.self) private var groceryListViewModel
    let groceryRecipe: GroceryRecipe

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                groceryListViewModel.toggleExpanded(groceryRecipe)
            }
        } label: {
            HStack(spacing: 12) {
                // image
                AsyncImage(url: groceryRecipe.recipe.imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(.systemGray4)
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                // title + qty of items to shop for
                VStack(alignment: .leading, spacing: 2) {
                    // title
                    Text(groceryRecipe.recipe.title)
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    
                    //qty
                    Text("Needs \(groceryRecipe.items.count) ingredient\(groceryRecipe.items.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                
                // expand/collapse button
                Image(systemName: groceryRecipe.isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    GroceryListView()
        .environment(GroceryListViewModel())
}
