//
//  CollectionsView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct CollectionsView: View {
    // list of collections w/ search and "+" button
    
    @Environment(RecipeViewModel.self) private var recipeViewModel // needs access to collections list
    @Environment(\.dismiss) private var dismiss // ability to close itself
    @State private var searchQuery: String = "" // search state
    @State private var showNewCollectionModal: Bool = false // whether or not to show the creation popup

    @State private var newCollectionName = "" // title of new collectiokn that user creates
    var filteredCollections: [Collection] {
        // list to display based on search results
        guard !searchQuery.isEmpty else { return recipeViewModel.collections }
        return recipeViewModel.collections.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) }
    }

    var body: some View {
        // collectionrows for each collection in filteredCollections
        List(filteredCollections) { collection in
            // link collection to CollectionView
            NavigationLink(value: collection) {
                CollectionRow(collection: collection)
            }
        }
        .listStyle(.plain)
        //search bar that modifies searchquery
        .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search collections")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // add new collection button
                Button {
                    // show the sheet to create a collection when tapped
                    showNewCollectionModal.toggle()
                } label: {
                    Image(systemName: "plus")
                }
                .foregroundStyle(.primary)
            }
        }
        // new collection sheet if button clicked to toggle
        .sheet(isPresented: $showNewCollectionModal) {
            // pass creation function to newCollectionSheet
            NewCollectionSheet() { name in
                recipeViewModel.newCollection(name: name)
            }
            .presentationDetents([.height(180)])
            .presentationDragIndicator(.visible)
        }
    }
}

private struct NewCollectionSheet: View {
    @Environment(\.dismiss) private var dismiss // ability to dismiss self
    let onCreate: (String) -> Void // function to call when user clicks create

    @State private var name: String = "" // empty name state
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                // field to input new collection name, associated with name state
                TextField("Collection name", text: $name)
                    .focused($isFocused)
            }
            .navigationTitle("New Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // buttons to go back or complete creation
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        onCreate(name) // call callback with name state
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    // can't create if there's no name
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear { isFocused = true } // automatically focus the input field
    }
}

private struct CollectionRow: View {
    // row containing image, collection name, and count
    let collection: Collection

    var body: some View {
        HStack(spacing: 12) {
            // left aligned image
            if let imageURL = collection.recipes.first?.imageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(.systemGray5)
                }
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.systemGray5))
                    .frame(width: 64, height: 64)
            }
            // name of collection above text
            VStack(alignment: .leading, spacing: 4) {
                Text(collection.name)
                    .font(.body)
                    .fontWeight(.semibold)
                Text("\(collection.recipes.count) Recipes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}


#Preview {
    NavigationStack {
        CollectionsView()
    }
    .environment(RecipeViewModel())
}
