//
//  BudgetView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct BudgetListView: View {
    
    @State var budgets:[Budget] = CarbureServer.getCurrentBudget()
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {

            List(budgets) { budget in
                
                if (budget.max != "0"){
                    
                    BudgetRowView(budget:budget)
                        .background(
                            NavigationLink("", destination: BudgetDetailView(budget:budget))
                                .opacity(0)
                        )
    
                }
            }
            
        } detail: {
            Text("Select a budget line")
        }
    }
}

#Preview {
    MainView()
}

