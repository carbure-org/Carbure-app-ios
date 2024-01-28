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
    
    let columns = [
           GridItem(.flexible()),
           GridItem(.flexible()),
    ]
    
    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: columns,
                spacing: 10) {
                    
                    ForEach(0 ..< 10) { item in
                        
                        if (insights.count > item){
                            cell(insight:insights[item])
                        }
                    }
                }
                .padding(.horizontal)
        }
    }

    /**
     * Generate a cell for the Insight dashboard
     */
    func cell(insight:Insight) -> some View {
           HStack {
               VStack(alignment: .leading) {
                   Text(insight.name)
                       .font(.caption)
                   Text(String(insight.amount)+"€")
                       .fontWeight(.semibold)
               }
               Spacer()
           }
           .frame(maxWidth: .infinity)
           .padding(20)
           .background(Color(uiColor: UIColor.getCustomColor(color:insight.color)))
           .cornerRadius(10)
           .foregroundColor(Color(.white))
           .padding(5)
       }
}

