//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    
    @State var transactions: [Transaction]?
    
    var body: some View {
        
        VStack {
            
            // Transaction list
            if let transactions {
          
                TransactionList(transactions: transactions)
         
            } else {
                Text("No data available")
            }
            
            Spacer()
    
        }
        .contentMargins(0)
        .task {
            do {
                transactions = try await Account.getPendingTransactions()
            } catch {
                transactions = nil
            }
        }
        
    }
}

#Preview {
    MainView()
}

