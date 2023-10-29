//
//  ContentView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI
import os

let logger = Logger(subsystem: Bundle.main.bundleIdentifier!, category: "network")

struct MainView: View {
    
    var body: some View {
        
        HStack {
            let date = Date()
            
            // App Title
            Text(date.monthName())
                .bold()
                .font(Font.custom("Helvetica Neue", size: 20.0))
                .frame(maxWidth: .infinity, alignment: .center)
            
            // Settings
            Image(systemName: "gearshape.fill")
            .renderingMode(.original)
            .frame(alignment: .trailing)
      
            
            Spacer()
        }.padding(20)
        
        TabView {
            
            // Display the list of the last transactions
            TransactionView()
            .tabItem {
                        Text("Transactions")
                        Image(systemName: "checklist")
            }
            
        
            // Display the budget view
            BudgetView()
            .tabItem {
                        Text("Budget")
                        Image(systemName: "chart.pie.fill")
            }
            
            // Display the budget view
            TrendView()
            .tabItem {
                        Text("Tendances")
                        Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
            }
                
        }
        .background(.green)
    }
}

#Preview {
    MainView()
}

