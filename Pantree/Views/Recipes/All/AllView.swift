//
//  AllView.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

struct AllView: View {
    // attach RecipeViewModel as an environment variable
    @Environment(RecipeViewModel.self) private var recipeViewModel
    @State private var searchQuery: String = "" // current search state
    @State private var searchTask: Task<Void, Never>? = nil // pending search (debouncing)

    var body: some View {
        // if there's no search, display the regular browsing view with different categories
        // if there is a search, display the results as just a scroll with 2 columns
        Group {
            if searchQuery.isEmpty {
                // regular browsing view
                sectionsView
            } else {
                // 2 column search results
                searchResultsView
            }
        }
        // recipes are searchable
        .searchable(text: $searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search recipes")
        .onChange(of: searchQuery) { _, newValue in
            searchTask?.cancel() // if pending task, cancel it
            guard newValue != "" else {return} // escape if the query is cleared, otherwise we fire unnecessarily
            
            searchTask = Task {
                // start by sleeping for 0.4s while the user is typing
                try? await Task.sleep(for: .milliseconds(400))
                // escape this task if it was cancelled by a new one
                guard !Task.isCancelled else { return }
                // otherwise, update results in RecipeViewModel
                await recipeViewModel.search(query: newValue)
            }
        }
        .task {
            // get sections if nothing is loaded in RecipeViewModel
            if recipeViewModel.sections.isEmpty {
                print("AllView: Loading sections")
                await recipeViewModel.loadSections()
            }
        }
    }

    // MARK: - Sections
    // regular categories view
    private var sectionsView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) { // if we add more sections or do an infinite scroll, this is useful
                if recipeViewModel.isLoadingSections {
                    // loading view while the api is called
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else if let error = recipeViewModel.error, recipeViewModel.sections.isEmpty {
                    // show an error if the api call fails
                    ContentUnavailableView(
                        "Can't Load Recipes",
                        systemImage: "wifi.exclamationmark",
                        description: Text(error)
                    )
                    .padding(.top, 40)
                    // retry button is easy since everything is already in RVM
                    Button("Try Again") {
                        Task { await recipeViewModel.loadSections() }
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    // if results are loaded with no error, render each section and its recipe children
                    ForEach(recipeViewModel.sections, id: \.title) { section in
                        // section is comprised of a title and a horizontal scrolling recipe list
                        VStack(alignment: .leading, spacing: 12) {
                            // title on top
                            Text(section.title)
                                .font(.title2)
                                .fontWeight(.bold)
                                .padding(.horizontal)

                            // horizontal scrolling recipe list
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 12) { // sections could get pretty long if we kept rendering while scrolling
                                    ForEach(section.recipes) { recipe in
                                        // link each recipe to open the RecipeView (this was set up in ContentView)
                                        NavigationLink(value: recipe) {
                                            RecipeCard(recipe: recipe)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
        }
    }

    // MARK: - Search Results

    private var searchResultsView: some View {
        // search results is just a 2 column scrolling view of recipes
        ScrollView {
            // display searching status if still calling api
            if recipeViewModel.isSearching {
                ProgressView()
                    .padding()
            } else if let error = recipeViewModel.error, recipeViewModel.searchResults.isEmpty, !recipeViewModel.isSearching {
                // display error if call fails
                ContentUnavailableView(
                    "Search Failed",
                    systemImage: "wifi.exclamationmark",
                    description: Text(error)
                )
            } else {
                // otherwise display the real results
                
                // grid with 2 columns
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    // each search result gets its own card
                    ForEach(recipeViewModel.searchResults) { recipe in
                        // link each card to open the recipeview (like in the other view)
                        NavigationLink(value: recipe) {
                            RecipeCard(recipe: recipe)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
        }
    }
}

// MARK: - Recipe Card

struct RecipeCard: View {
    let recipe: Recipe // recipe that the card displays
    
    @State private var showAddToCollection = false // state for when users click the add to collection button

    var body: some View {
        // stack of image + add to collection button, title, and tags
        VStack(alignment: .leading, spacing: 8) {
            // image w/ button in top right
            ZStack(alignment: .topTrailing) { // image fills the stack and button is top trailing
                // square image
                AsyncImage(url: recipe.imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    // if image doesn't load for some reason, just put a gray card
                    Color(.systemGray5)
                }
                // rounded 160x160
                .frame(width: 160, height: 160, alignment: .leading)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // button on top of the image in the top right corner
                Button {
                    // toggle addToCollection sheet
                    showAddToCollection.toggle()
                } label: {
                    Image(systemName: "plus.square.fill.on.square.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .shadow(radius: 2)
                }
                .padding(8)
            }
            
            // name of recipe
            Text(recipe.title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .lineLimit(1)
                // limit width to same size as zstack
                .frame(maxWidth: 160, alignment: .leading)
            
            // time and # of servings as tags for each card
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: "clock")
                    Text("\(recipe.formattedTime )")
                }
                HStack(spacing: 3) {
                    Image(systemName: "person.2")
                    Text("Serves \(recipe.servings)")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        // addToCollection sheet shown if state is true
        .sheet(isPresented: $showAddToCollection) {
            AddToCollectionSheet(recipe: recipe)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                // was kind of hard to read when the material was more see through
                .background(.thickMaterial)
        }
        
    }
}

#Preview {
    NavigationStack {
        AllView()
            .environment(RecipeViewModel())
    }
}
