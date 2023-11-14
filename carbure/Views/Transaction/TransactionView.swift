//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    
    @State var transactions = CarbureServer.getTransactions()

    var body: some View {
        
        VStack {
            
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

