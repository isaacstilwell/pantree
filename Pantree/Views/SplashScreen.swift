//
//  SplashScreen.swift
//  Pantree
//
//  Created by Isaac Stilwell on 3/8/26.
//

import SwiftUI

struct SplashScreen: View {
    var body: some View {
        VStack {
            Image("TreeIcon")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 200, height: 200)
            Text("Pantree")
                .font(.largeTitle)
                .foregroundStyle(.black)
            Text("By Isaac Stilwell")
                .font(.title2)
                .foregroundStyle(.black)
                
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.yellow)
    }
        
        
}

#Preview {
    SplashScreen()
}
