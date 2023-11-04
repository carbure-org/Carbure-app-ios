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
                    
                    NavigationLink(destination: BudgetGraphView(budget:budget)) {
                       
                        BudgetRowView(budget: <#T##Budget#>)
                        
                    }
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

