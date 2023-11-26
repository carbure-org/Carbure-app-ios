//
//  TransactionList.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionListView: View {
    
    @Binding var transactions : [Transaction]
    @Binding var pointedFilter: Bool
    
    @State var categoryId: Int = -1
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {
            
            List($transactions) { $transaction in
                
                // We show all the transactions or only the transaction to point
                if (pointedFilter == false   || (pointedFilter == true && !transaction.isPointed())) {
                    
                    let category : Category = CarbureServer.getCategory(categoryId: transaction.category)
                    
                    // We display the transactions for a specific category if a category has been set
                    if Int(transaction.category) == categoryId
                        ||  (categoryId != 0 && Int(category.parent_category) == categoryId)
                        || categoryId == -1 {
                        
                        // We allow to open the detail view on the main view when the transaction list is not linked to a category
                        if(categoryId == -1){
                            TransactionRowView(transaction: $transaction)
                                .background(
                                    NavigationLink("", destination: TransactionDetailView(transaction: $transaction))
                                        .opacity(0)
                                )
                        } else {
                            TransactionRowView(transaction: $transaction)
                        }
                    }
                }
            }
            
        } detail: {
                 Text("Select a transaction")
        }
    }
}
