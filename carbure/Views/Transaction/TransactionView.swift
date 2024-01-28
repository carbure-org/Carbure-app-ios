//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    
    @Binding var transactions : [Transaction]
    @Binding var pointedFilter: Bool

    var body: some View {
        
        VStack {
            
            // Transaction list
            if (!transactions.isEmpty) {
          
                TransactionListView(transactions: $transactions, pointedFilter: $pointedFilter)
         
            } else {
                Text("Aucune transaction trouvée")
                    .font(Font.custom("Futura Medium", size: 14))
            }
            
            Spacer()
    
        }
        .contentMargins(0)
    }
}

