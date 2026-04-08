//
//  PantryCategoryView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct PantryCategoryView: View {
    // view for an individual pantry category - just a list of items with an edit button to remove them
    
    @Environment(PantryViewModel.self) private var pantryViewModel
    let category: PantryCategory // category this view displays

    @State private var isEditing: Bool = false // editing state

    var items: [PantryIngredient] {
        pantryViewModel.items(for: category) // list of PantryIngredients in the category
    }

    var body: some View {
        // list of ingredients
        List {
            ForEach(items) { item in
                PantryIngredientRow(item: item)
                // add ability to swipe to delete
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            pantryViewModel.remove(item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            .onDelete { indexSet in // for regular deletion via edit button
                indexSet.forEach { pantryViewModel.remove(items[$0]) }
            }
        }
        .listStyle(.plain)
        .toolbarBackground(.yellow, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // edit button that toggles edit mode
                Button(isEditing ? "Done" : "Edit") {
                    isEditing.toggle()
                }
            }
        }
        .navigationTitle(category.rawValue)
        // edit mode for the list based on isEditing
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
    }
}

// MARK: - Row

struct PantryIngredientRow: View {
    // ingredient row is an image, then the name of the ingredient, then the quantity
    @Environment(PantryViewModel.self) private var pantryViewModel
    let item: PantryIngredient

    var body: some View {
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

            Spacer()
            
            // quantity
            Text(formattedAmount)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    var formattedAmount: String {
        // format amount to 1 decimal or none if whole number
        let formatted = item.amount.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(item.amount))
            : String(format: "%.1f", item.amount)
        return item.unitShort.isEmpty ? formatted : "\(formatted) \(item.unitShort)"
    }
}

#Preview {
    NavigationStack {
        PantryCategoryView(category: .fridge)
            .environment(PantryViewModel())
    }
}
