
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionDetailView: View {
    
    @Binding var transaction : Transaction
    
    var body: some View {

        VStack {

            VStack {
                // Get the Category for this transaction
                let category =  CarbureServer.getCategory(categoryId: transaction.category)

                // The Category of transaction
                Image(systemName: category.getIcon())
                    .font(.largeTitle)
                    .frame(width: 50, height: 50)
                    .padding(8)
                    .background(Color(uiColor: category.getColor()))
                    .foregroundColor(.white)

                // The transaction amount
                Text(category.name)
                    .font(.title3)
                    .padding(10)
                    .foregroundColor(Color(uiColor:category.getColor()))
                
                // The transaction amount
                Text(transaction.amount+" €")
                    .font(.largeTitle)
                    .padding(10)
                
                // The transaction label
                Text(transaction.label)
                    .font(.subheadline)
                    .padding(20)
                    .background(Color(uiColor:category.getColor()).opacity(0.2))
                    .frame(maxWidth: .infinity)
                
                // The date and the card numer
                Text(transaction.getRealDateFormatted())
                    .font(.caption)
                    .padding(10)
                
                // The card number for this transaction
                Text(transaction.card).font(.caption).padding(10)
               
                Spacer()
                
                HStack{
                    
                    // Change the category
                    NavigationLink(destination: CategoryListView(transaction: $transaction, parentCategory: "0")) {
                        
                        HStack {
                            Image(systemName: "rectangle.stack.fill")
                            Text("Categoriser")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(5)
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                    
                    
                    // Point the transaction
                    if !transaction.isPointed(){
                        Button {
                            
                            // Point the transaction
                            CarbureServer.pointTransaction(transaction: &transaction)
                            
                        } label: {
                            HStack {
                                Image(systemName: "wand.and.rays.inverse")
                                Text("Pointer")
                            }
                            .frame(maxWidth: .infinity)
                            .padding(5)
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                    }
                }

            }
            .padding(20)

        }

    }
    
}

