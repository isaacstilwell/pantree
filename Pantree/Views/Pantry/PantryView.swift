//
//  PantryView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct PantryView: View {
    // main pantry view displays the four categories as cards, an add items button, and a ready to cook button
    
    @AppStorage("seenPantryTutorial") private var hasSeenTutorial: Bool = false // tutorial seen state
    
    @Environment(PantryViewModel.self) private var pantryViewModel
    @State private var selectedCategory: PantryCategory? = nil // when a category is clicked, change this
    @State private var showAddToPantry: Bool = false // addToPantrySheet state
    @State private var showReadyToCook: Bool = false // readyToCooksheet state
    @State private var selectedRecipe: Recipe? = nil // selectedRecipe from readyToCookSheet
    @State private var showTutorial: Bool = false // tutorial display state

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // category cards
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(PantryCategory.allCases) { category in
                        NavigationLink(value: category) {
                            PantryCategoryTile(
                                category: category,
                                itemCount: pantryViewModel.items(for: category).count
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                
                // buttons
                VStack(spacing: 12) {
                    Button {
                        // toggle addToPantry sheet
                        print("opening addToPantrySheet")
                        showAddToPantry.toggle()
                    } label: {
                        Label("Add items to pantry", systemImage: "plus.circle")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray5))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }

                    Button {
                        // toggle readyToCook sheet
                        print("opening readyToCookSheet")
                        showReadyToCook.toggle()
                    } label: {
                        Label("Ready to cook", systemImage: "frying.pan.fill")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.yellow)
                            .foregroundStyle(.black)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .toolbarBackground(.yellow, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("My Pantry")
            .toolbarColorScheme(.light, for: .navigationBar)
            .navigationDestination(for: PantryCategory.self) { category in
                // set up nav for pantry categories
                PantryCategoryView(category: category)
            }
            .navigationDestination(item: $selectedRecipe) { recipe in
                // set up nav for recipes from ready to cook button
                RecipeView(recipe: recipe)
            }
            // add to pantry sheet if add items to pantry clicked
            .sheet(isPresented: $showAddToPantry) {
                AddToPantrySheet()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .background(.thickMaterial)
            }
            // ready to cook sheet if ready to cook clicked
            .sheet(isPresented: $showReadyToCook) {
                ReadyToCookSheet { recipe in // callback that updates selectedRecipe
                    selectedRecipe = recipe
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .background(.thickMaterial)
            }
            
            // tutorial
            .alert("Welcome to your pantry!", isPresented: $showTutorial, actions: {
                Button("Dismiss") { showTutorial.toggle() }
            }, message: {
                Text("This is your ingredient inventory. Find recipes you can make by tapping 'Ready to cook'!")
            })
            
            // tutorial state update
            .onAppear {
                if !hasSeenTutorial {
                    showTutorial = true
                    hasSeenTutorial = true
                }
            }
        }
    }
}

// MARK: - Category Tile

struct PantryCategoryTile: View {
    // clickable card that opens a pantry category view
    
    let category: PantryCategory
    let itemCount: Int

    var body: some View {
        // centered image, left aligned category name, left aligned # of items in category
        VStack(alignment: .leading, spacing: 8) {
            // image icon
            Image(systemName: category.icon)
                .font(.system(size: 40))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 12)

            Spacer()
            
            // category title
            Text(category.rawValue)
                .font(.headline)
                .foregroundStyle(.primary)
            // # items in category
            Text("\(itemCount) items")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    PantryView()
        .environment(PantryViewModel())
}
