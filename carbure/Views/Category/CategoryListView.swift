//
//  CategoryListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 14/11/2023.
//

import SwiftUI

struct CategoryListView: View {
    
    @Binding var transaction: Transaction
    @State var parentCategory: Int
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        
        // We show all the transactions
        NavigationSplitView {

            let categories:[Category] = CarbureServer.getCategories()
            
            List(categories) { category in
                
                // We filter on the category ID
                if (category.parent_category == parentCategory) {
                    
                    Button(action:{onButtonPressed(category: category, categories: categories)  }){
                        Label(category.name, systemImage: category.getIcon())
                            .font(Font.custom("Futura Bold", size: 13))
                            .foregroundColor(Color(uiColor: category.getColor()))
                    }
                }
            }
            
        } detail: {
            Text("Select a category")
        }
    }
    
    /**
     * When the user select a category
     */
    func onButtonPressed(category:Category, categories:[Category]){
        
        if (category.hasChildren(categories:categories)){
            
            // The category has children, we display the childrens
            parentCategory = category.id
            
        } else {
            
            // No children, we update the category
            CarbureServer.updateTransactionCategory(transaction: &transaction,categoryId:category.id)
     
            self.presentationMode.wrappedValue.dismiss()
        }
    }
}


#Preview {

    @Previewable @State var transaction: Transaction = Transaction(id: 1, date: "2023-11-14", rdate: "2023-11-14", type: 0, label: "Test", category: 0, amount: 10.0, card: "Test", pointed: 0)
    CategoryListView(transaction: $transaction, parentCategory: 0)
    
}
