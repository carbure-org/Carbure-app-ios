//
//  TrendView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct InsightView: View {
    @State var selection: Int = 0
    
    var body: some View {
        
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 120), spacing: 16)],
            spacing: 16) {

            ForEach(0 ..< 10) { item in
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 100)
                    .shadow(radius: 105)
            }
        }
        .padding()
    }
}

#Preview {
    InsightView()
}

