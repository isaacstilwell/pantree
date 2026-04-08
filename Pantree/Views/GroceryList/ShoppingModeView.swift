//
//  ShoppingModeView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct ShoppingModeView: View {
    // tutorial state from AppStorage
    @AppStorage("seenShoppingModeTutorial") private var hasSeenTutorial: Bool = false
    
    @Environment(GroceryListViewModel.self) private var groceryListViewModel
    @Environment(\.dismiss) private var dismiss // this is technically a sheet so we want it to dismiss itself
    @Environment(PantryViewModel.self) private var pantryViewModel
    
    @State private var showCompleteConfirmation = false
    @State private var showTutorial = false

    var checkedItems: [GroceryIngredient] {
        groceryListViewModel.allItems.filter { $0.isChecked }
    }
    
    var groupedItems: [(aisle: String, items: [GroceryIngredient])] {
        // create array of tuples for each aisle with all of that aisle's ingredients
        
        let all = groceryListViewModel.allItems
        let grouped = Dictionary(grouping: all) { $0.ingredient.aisle ?? "Other" } // group items with key aisle
        return grouped
            .map { (aisle: $0.key, items: $0.value) }  //map to an array
            .sorted { $0.aisle < $1.aisle } //sort
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                    ForEach(groupedItems, id: \.aisle) { group in
                        // section for each aisle
                        Section {
                            ForEach(group.items) { item in
                                // row for each item in section
                                ShoppingRow(item: item) {
                                    // callback toggles checked status
                                    groceryListViewModel.toggleChecked(item)
                                }
                                .padding()
                                Divider().padding(.leading, 72)
                            }
                        } header: {
                            Text(group.aisle)
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.background)
                        }
                    }
                }
            }
            .toolbarBackground(.yellow, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Shopping")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Complete") {
                        showCompleteConfirmation.toggle()
                    }
                }
            }
            
            //tutorial
            .alert("Shopping mode", isPresented: $showTutorial, actions: {
                Button("Dismiss") { showTutorial.toggle() }
            }, message: {
                Text("Check off items as you find them. When you're done, they'll be added to your pantry.")
            })
            
            // add items notification
            .alert("Add \(checkedItems.count) items to pantry?", isPresented: $showCompleteConfirmation) {
                Button("Add") {
                    for item in checkedItems {
                        pantryViewModel.add(groceryItem: item)
                        groceryListViewModel.remove(ingredient: item.ingredient)
                    }
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            }
            
            // tutorial only appears once
            .onAppear {
                if !hasSeenTutorial {
                    showTutorial = true
                    hasSeenTutorial = true
                }
            }
        }
    }
}

// MARK: - Shopping Row

private struct ShoppingRow: View {
    // image of ingredient, then name, then quantity, then checkbox
    
    let item: GroceryIngredient
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                // image
                AsyncImage(url: item.ingredient.imageURL()) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Color(.systemGray5)
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                // name
                Text(item.ingredient.name)
                    .font(.body)
                    .foregroundStyle(item.isChecked ? .secondary : .primary)
                    .strikethrough(item.isChecked)

                Spacer()
                
                //  qty
                Text(formattedAmount)
                    .font(.body)
                    .foregroundStyle(.secondary)
                
                // checkbox toggle
                Image(systemName: item.isChecked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundStyle(item.isChecked ? .yellow : .secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    var formattedAmount: String {
        let formatted = item.amount.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(item.amount))
            : String(format: "%.1f", item.amount)
        return item.unitShort.isEmpty ? formatted : "\(formatted) \(item.unitShort)"
    }
}

#Preview {
    @Previewable @State var toggled: Bool = true
    ShoppingModeView()
        .environment(GroceryListViewModel())
        .environment(PantryViewModel())
}
