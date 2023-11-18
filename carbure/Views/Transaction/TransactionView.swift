//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    
    @Binding var transactions : [Transaction]

    var body: some View {
        
        VStack {
            
            // Transaction list
            if  !transactions.isEmpty {
          
                TransactionListView(transactions: $transactions)
         
            } else {
                Text("No transactions available")
            }
            
            Spacer()
    
        }
        .contentMargins(0)
    }
}

