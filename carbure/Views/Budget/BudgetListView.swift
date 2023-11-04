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
        
        HStack {
            
            List(budgets) { budget in
                
                if (budget.max != "0"){

                    ProgressBarView(budget:budget).padding(40)
                }
            }
        }
    }
}

#Preview {
    MainView()
}

