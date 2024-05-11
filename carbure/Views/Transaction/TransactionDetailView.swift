
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionDetailView: View {
    
    @Binding var transaction : Transaction
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {

        ZStack {

            // Get the Category for this transaction
            let category =  CarbureServer.getCategory(categoryId: transaction.category)

            LinearGradient(colors: [.white, Color(uiColor: category.getColor())],
                           startPoint: .top,
                           endPoint: .bottom)
            .opacity(0.2)
            
            VStack {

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
                Text(transaction.getAmount())
                    .font(.largeTitle)
                    .padding(10)
                
                // The transaction label
                Text(transaction.label)
                    .font(.subheadline)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .overlay(
                        Rectangle()
                            .stroke(Color(uiColor:category.getColor()), lineWidth: 1)
                            .background(Color(uiColor:category.getColor()).opacity(0.2))
                    )
                
                // The date and the card numer
                Text(transaction.getRealDateFormatted())
                    .font(.caption)
                    .padding(10)
                
                // The card number for this transaction
                Text(transaction.card).font(.caption).padding(10)
               
                Spacer()
                
                HStack{
                    
                    // Change the category
                    NavigationLink(destination: CategoryListView(transaction: $transaction, parentCategory: 0)) {
                        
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
                    Button {
                        CarbureServer.pointTransaction(transaction: &transaction)
                        self.presentationMode.wrappedValue.dismiss()
                        
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.square.fill")
                            Text("Pointer")
                        }
                        .frame(maxWidth: .infinity)
                        .padding(5)
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                    .disabled(transaction.isPointed())
                }

            }
            .padding(20)

        }

    }
 
}

