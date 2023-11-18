//
//  CategoryListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 14/11/2023.
//

import SwiftUI

struct CategoryListView: View {
    
    @State var transaction: Transaction
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {

            let categories:[Category] = CarbureServer.getCategories()
            
            List(categories) { category in
                
                if(transaction.getType() == category.type){
                    if (category.parent_category == "0") {
                        Button(action:{onButtonPressed(category: category)  }){
                            Label(category.name, systemImage: category.getIcon())
                                .font(Font.custom("Futura Bold", size: 13))
                                .foregroundColor(Color(uiColor: category.getColor()))
                        }
                    }
                }

            }
            
        } detail: {
            Text("Select a category")
        }
    }
    
    func onButtonPressed(category:Category){
        CarbureServer.updateTransactionCategory(transactionId:transaction.id,categoryId:category.id)
        self.presentationMode.wrappedValue.dismiss()
    }
}
