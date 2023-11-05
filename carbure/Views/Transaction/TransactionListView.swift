//
//  TransactionList.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionListView: View {
    
   @State var transactions : [Transaction]
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {
            List(transactions) { transaction in
                
                TransactionRowView(transaction: transaction)
                    .background(
                        NavigationLink("", destination: TransactionDetailView(transaction: transaction))
                            .opacity(0)
                    )
                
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
