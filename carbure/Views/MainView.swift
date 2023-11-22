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
    @State var pointedFilter: Bool
    
    // Month date to use
    @State  var date = Date()
    
    var body: some View {
        
        HStack {

            // Settings
            Image(systemName: "line.3.horizontal")
                .frame(alignment: .leading)
                .font(.system(size: 22))
                .padding(5)

            Spacer()
            
            // Previous month
            Button(action: previousMonth) {
                Label("", systemImage: "arrowtriangle.left.fill")
            }.opacity(0.4)
            
            // Current date
            Text(date.monthName())
                .bold()
                .font(Font.custom("Helvetica Neue", size: 20.0))

            // Next Month
            Button(action: nextMonth) {
                Label("", systemImage: "arrowtriangle.right.fill")
            }.opacity(0.4)
     
            
            Spacer()
            
            // Filter pointed transactions
            Toggle("", isOn: $pointedFilter)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: .orange))
                    
            
        }.padding(20)
            .background(Color.pink)
            .foregroundColor(Color.white)
        
        TabView {
            
            // Display the list of the last transactions
            TransactionView(transactions: $transactions, pointedFilter: $pointedFilter)
            .tabItem {
                Text(String(transactions.count)+" Transactions")
                Image(systemName: "checkmark.rectangle.stack")
            }
            
            // Display the budget view
            BudgetListView(budgets: $budget, transactions: $transactions, pointedFilter:$pointedFilter)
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
    
    func previousMonth(){
        date = Calendar.current.date(byAdding: .month, value: -1, to: date)!
    }
    
    func nextMonth(){
        
        if (Date() > Calendar.current.date(byAdding: .month, value: 1, to: date)!){
            date = Calendar.current.date(byAdding: .month, value: 1, to: date)!
        }
    }

}

