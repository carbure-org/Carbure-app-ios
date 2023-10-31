//
//  TransactionList.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionList: View {
    
   @State var transactions : [Transaction]
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {
            List(transactions) { transaction in
                NavigationLink(destination: TransactionDetail(transaction: transaction)) {
                    TransactionRow(transaction: transaction)
                }
            }
        } detail: {
                 Text("Select a transaction")
        }
    }
}

#Preview {
    TransactionList(transactions:CarbureServer.getPendingTransactions())
}
