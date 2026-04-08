//
//  PantreeApp.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/5/26.
//

import SwiftUI

@main
struct PantreeApp: App {
    
    @AppStorage("showGroceryListTutorial") private var showGroceryListTutorial = false
    @AppStorage("showShoppingModeTutorial") private var showShoppingModeTutorial = false
    @AppStorage("showPantryTutorial") private var showPantryTutorial = false
    
    init() {
        UserDefaults.standard.register(defaults: ["name_preference" : "Isaac Stilwell"])
        if UserDefaults.standard.object(forKey: "first_login") == nil {
            UserDefaults.standard.set(Date().formatted(), forKey: "first_login")
        }
        UserDefaults.standard.synchronize()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
