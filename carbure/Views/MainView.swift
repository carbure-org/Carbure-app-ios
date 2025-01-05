//
//  ContentView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

struct MainView: View {
    
    @Binding var transactions: [Transaction]
    @Binding var budgets: [Budget]
    @Binding var insights: [Insight]
    
    // Filter for unpointed transactions.
    @State var pointedFilter: Bool
    
    // Month date to use for the views.
    @State  var date = Date()
    
    var body: some View {
        
        // Side bar
        HStack {

            // Settings
            Button(action: showMenu) {
                Image(systemName: "line.3.horizontal")
                    .frame(alignment: .leading)
                    .font(.system(size: 22))
                    .padding(5)
            }
         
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
        
        
        // Tab view with the main content.
        TabView {
            
            // Display the list of the last transactions
            TransactionView(transactions: $transactions, pointedFilter: $pointedFilter)
            .tabItem {
                Text(String(transactions.count)+" Transactions")
                Image(systemName: "checkmark.rectangle.stack")
            }
            
            // Display the budget view
            BudgetListView(budgets: $budgets, transactions: $transactions, pointedFilter:$pointedFilter, date: $date)
            .tabItem {
                Text("Budget")
                Image(systemName: "gauge.open.with.lines.needle.33percent")
            }
            
            // Display the budget view
            InsightView(insights: $insights)
            .tabItem {
                Text("Insights")
                Image(systemName: "wand.and.stars")
            }
        }
    }
    
    /**
     * Move to the previuous month in the side bar.
     */
    func previousMonth(){
        date = Calendar.current.date(byAdding: .month, value: -1, to: date)!
        loadData()
    }
    
    /**
     * Move to the next month in the side bar
     */
    func nextMonth(){
        date = Calendar.current.date(byAdding: .month, value: 1, to: date)!
        loadData()
    }
    
    /**
     * Move to the next month in the side bar
     */
    func showMenu(){
        // TODO
    }
    
    /**
     * Load the data : transaction and budget ins session
     */
    func loadData(){
        CarbureServer.loadTransactions(date: date, completion: setTransactions(transactions:))
        CarbureServer.loadBudgets(date: date, completion: setBudgets(budgets:))
        CarbureServer.loadInsights(date: date, completion: setInsights(insights:))
    }
    
    /**
     * Set the transactions in the view
     */
    func setTransactions(transactions:[Transaction]){
        self.transactions = transactions
    }
    
    /**
     * Set the budget in the session.
     */
    func setBudgets(budgets:[Budget]){
        self.budgets = budgets
    }

    /**
     * Set the transactions in the view
     */
    func setInsights(insights:[Insight]){
        self.insights = insights
    }
}

