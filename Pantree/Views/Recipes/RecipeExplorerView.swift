//
//  RecipeExplorerView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

enum RecipeTab {
    // there are two tabs - all view (infinite scroll) and collections
    case all, collections
}

struct RecipeExplorerView: View {
    @State private var selectedTab: RecipeTab = .all // which tab is selected
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // picker to switch between all and collections by changing the selectedTab state
                Picker("", selection: $selectedTab) {
                    Text("All").tag(RecipeTab.all)
                    Text("Collections").tag(RecipeTab.collections)
                }
                .pickerStyle(.segmented)
                .padding()
                
                // render view according to which tab is selected
                switch selectedTab {
                case .all:
                    AllView()
                case .collections:
                    CollectionsView()
                }
            }
            
            // set up navigation destinations for Recipe objects and Collection objects
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeView(recipe: recipe)
            }
            .navigationDestination(for: Collection.self) { collection in
                CollectionView(collectionID: collection.id)
            }
            
            // add title and make header yellow
            .navigationTitle("Recipes")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.yellow, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
    }
}

#Preview {
    RecipeExplorerView()
        .environment(RecipeViewModel())
}
