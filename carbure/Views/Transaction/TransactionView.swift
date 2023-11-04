//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {

    var body: some View {
        
        VStack {
            
            let transactions = CarbureServer.getPendingTransactions()
            
            // Transaction list
            if  !transactions.isEmpty {
          
                TransactionListView(transactions: transactions)
         
            } else {
                Text("No transactions available")
            }
            
            Spacer()
    
        }
        .contentMargins(0)
    }
}

#Preview {
    MainView()
}

