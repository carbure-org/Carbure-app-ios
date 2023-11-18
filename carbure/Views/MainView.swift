//
//  ContentView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

struct MainView: View {
    
    @State var transactions: [Transaction]
    @State var budget: [Budget]
    
    var body: some View {
        
        HStack {

            // Settings
            Image(systemName: "line.3.horizontal")
                .frame(alignment: .leading)
                .font(.system(size: 22))
                .padding(5)

            // Current date
            let date = Date()
            Text(date.monthName())
                .bold()
                .font(Font.custom("Helvetica Neue", size: 20.0))
                .frame(maxWidth: .infinity, alignment: .center)

            Spacer()
            
        }.padding(20)
            .background(Color.pink)
            .foregroundColor(Color.white)
        
        TabView {
            
            // Display the list of the last transactions
            TransactionView(transactions: $transactions)
            .tabItem {
                Text(String(transactions.count)+" Transactions")
                Image(systemName: "checkmark.rectangle.stack")
            }
            
            // Display the budget view
            BudgetListView(budgets: $budget, transactions: $transactions)
            .tabItem {
                Text("Budget")
                Image(systemName: "gauge.open.with.lines.needle.33percent")
            }
            
            // Display the budget view
            InsightView()
            .tabItem {
                Text("Insights")
                Image(systemName: "wand.and.stars")
            }
                
        }
       
    }

}

