//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//

import SwiftUI

struct BudgetDetailView: View {
    
    @State var budget : Budget
    @State private var showPopup = false
    
    @Binding var transactions : [Transaction]
    @Binding var pointedFilter : Bool
    @Binding var date : Date
    
    var body: some View {
        
        // Gear button to edit the budget
        HStack{
            
            Spacer()
            
            // Edit the budget for the current month and the current category
            Button(action: {
                showPopup = true
            }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 20))
                    .foregroundColor(Color(uiColor: .black))
            }.padding(10)
            
        }
        
        // The Graph or Budget Editor and the list of transactions
        ZStack{
            
            // Get the category
            let category :Category = CarbureServer.getCategory(categoryId: budget.id)
            
            // Linear gradient for the background
            LinearGradient(colors: [.white, Color(uiColor: category.getColor())],
                           startPoint: .top,
                           endPoint: .bottom)
            .opacity(0.2)
            
            // We display the budget detail
            VStack{

                // We display the budget editor
                if showPopup {
                   BudgetEditView(
                       showPopup: $showPopup,
                       budget: $budget,
                       date: $date
                   )
                   // Pour un effet de transition plus fluide.
                   .transition(.opacity)
                   .animation(.easeInOut, value: showPopup)
                   
               } else {
                   
                   // We show the graph for the budget
                   BudgetGraphView(budget:budget)
                       .transition(.opacity)
                       .animation(.easeInOut, value: showPopup)
               }

                // We list the transactions
                TransactionListView(transactions: $transactions, pointedFilter: $pointedFilter, categoryId: budget.id)
                
            }
        }
    }
}

#Preview {
//    
//    SplashScreenView()
//    
//    // A fake budget
//    let budget = Budget(id: 1, name: "Test", budget: 1000, consummed: 100, progress: 0.1)
//    
//    // A fake transaction
//    let transaction = Transaction(id: 1, date: "2023-11-14", rdate: "2023-11-14", type: 0, label: "Test", category: 0, amount: 10.0, card: "Test", pointed: 0)
//    
//    // A fake transaction list
//    let transactions = [transaction]
//    
//    // A fake pointed filter
//    let pointedFilter = false
//    
//    // The preview
//    BudgetDetailView(budget: budget, transactions: .constant(transactions), pointedFilter: .constant(pointedFilter))

}
