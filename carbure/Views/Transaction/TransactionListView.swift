//
//  TransactionList.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionListView: View {
    
   @State var transactions : [Transaction]
   @State var categoryId: Int = -1
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {
            List(transactions) { transaction in
                
                // We display the transactions for a specific category if a category has been set
                if Int(transaction.category) == categoryId
                    ||  Int(CarbureServer.getCategory(categoryId: transaction.category).parent_category) == categoryId
                    || categoryId == -1 {
                    
                    TransactionRowView(transaction: transaction)
                        .background(
                            NavigationLink("", destination: TransactionDetailView(transaction: transaction))
                                .opacity(0)
                        )
                }
                
            } .refreshable {
                transactions = CarbureServer.getPendingTransactions(forceUpdate: true)
            }
            
        } detail: {
                 Text("Select a transaction")
        }
    }
}

#Preview {
    TransactionListView(transactions:CarbureServer.getPendingTransactions())
}
