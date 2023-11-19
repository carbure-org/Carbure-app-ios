//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//

import SwiftUI

struct BudgetDetailView: View {
    
    @State var budget : Budget
    @Binding var transactions : [Transaction]
    @Binding var pointedFilter : Bool
    
    var body: some View {
        
        
        ZStack{
            
            let category :Category = CarbureServer.getCategory(categoryId: budget.id)
            
            LinearGradient(colors: [.white, Color(uiColor: category.getColor())],
                           startPoint: .top,
                           endPoint: .bottom)
            .opacity(0.2)
            
            VStack{

                // We show the graph
                BudgetGraphView(budget:budget)
                
                // We list the transactions
                TransactionListView(transactions: $transactions, pointedFilter: $pointedFilter, categoryId: Int(budget.id)!)
                
            }
            
        }
    }
}

