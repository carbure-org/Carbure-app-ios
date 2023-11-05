//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//

import SwiftUI

struct BudgetDetailView: View {
    
    @State var budget : Budget
    
    var body: some View {
        
        VStack{
            
            
            // We show the graph
            BudgetGraphView(budget:budget)
            
            // We list the transactions
            TransactionListView(transactions: CarbureServer.getPendingTransactions(),categoryId: Int(budget.id)!)
            
        }
    }
}

