//
//  ContentView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct ContentView: View {
    // initialize view models (will be used as environment objects)
    @State private var recipeViewModel = RecipeViewModel()
    @State private var groceryListViewModel = GroceryListViewModel()
    @State private var pantryViewModel = PantryViewModel()
    
    @State private var showSplash: Bool = true // splash screen state
    @State private var showRatingAlert: Bool = false // rating alert state (for requirement)
    
    var body: some View {
        // show splash screen for 2 seconds on load
        if showSplash {
            SplashScreen()
                .onTapGesture { showSplash = false } // tap to dismiss
            
                // dismiss automatically after 2 seconds
                .task {
                    try? await Task.sleep(for: .seconds(2))
                    withAnimation(.easeOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
        }
        else {
            // 3 tabs for recipes, grocery list, and pantry view
            TabView {
                Tab("Recipes", systemImage: "book.closed.fill") {
                    RecipeExplorerView()
                }
                Tab("List", systemImage: "cart.fill") {
                    GroceryListView()
                }
                Tab("Pantry", systemImage: "carrot.fill") {
                    PantryView()
                }
            }
            // put view models in environment
            .environment(recipeViewModel)
            .environment(groceryListViewModel)
            .environment(pantryViewModel)
            
            // increment launch count and store in UserDefaults
            .onAppear {
                // extract count from UserDefaults and increment
                let count = UserDefaults.standard.integer(forKey: "launch_count") + 1
                
                // if 3rd launch, turn on showRatingAlert
                if count == 3 {
                    showRatingAlert = true
                }
                // update it only until UserDefaults has launch_count == 3, since count alwyas == 4 after this
                if count <= 3 {
                    UserDefaults.standard.set(count, forKey: "launch_count")
                }
            }
            // when showRatingAlert is true, show the alert
            .alert("Enjoying Pantree?", isPresented: $showRatingAlert) {
                Button("Rate on App Store") { } // no-op since we aren't in the app store rn
                Button("Not Now", role: .cancel) { }
            } message: {
                Text("Help us out by leaving a rating!")
            }
        }
    }
}

#Preview {
    ContentView()
}
