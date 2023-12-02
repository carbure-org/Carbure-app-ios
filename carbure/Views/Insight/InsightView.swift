//
//  TrendView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct InsightView: View {
    
    @Binding var insights: [Insight]
    
    @State var selection: Int = 0
    
    var body: some View {
        
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 120), spacing: 16)],
            spacing: 16) {

            ForEach(0 ..< 10) { item in
                
                if (insights.count > item){
                    Text(insights[item].name + " : " + String(insights[item].amount))
                        .padding()
                        .frame(height: 100)
                        .background(Rectangle().fill(Color.gray).shadow(radius: 105))
                }
            }
        }
        .padding()
    }
}

