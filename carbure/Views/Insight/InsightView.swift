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
                            cell(header:insights[item].name,text:String(insights[item].amount)+"€",color:UIColor.systemPink)
                        }
                    }
                }
                .padding(.horizontal)
        }
    }

    func cell(header: String, text: String, color: UIColor) -> some View {
           HStack {
               VStack(alignment: .leading) {
                   Text(header)
                       .font(.caption)
                   Text(text)
                       .fontWeight(.semibold)
               }
               Spacer()
           }
           .frame(maxWidth: .infinity)
           .padding(20)
           .background(Color(uiColor: color))
           .cornerRadius(10)
           .foregroundColor(Color(.white))
           .padding(5)
       }
}

