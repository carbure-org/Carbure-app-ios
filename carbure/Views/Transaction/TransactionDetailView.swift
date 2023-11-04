
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionDetailView: View {
    
    @State var transaction : Transaction
    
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
                Text(transaction.amount+"€").font(.largeTitle).padding(10)
                
                // The transaction label
                Text(transaction.label).font(.subheadline).padding(10)
                
                // The date and the card numer
                Text(transaction.getRealDate()).font(.caption).padding(10)
                
                // The card number for this transaction
                Text(transaction.card).font(.caption).padding(10)
               
                Spacer()
                
                // The button to point the transaction
                if !transaction.isPointed(){
                    Button {
                        
                    } label: {
                        VStack {
                            Image(systemName: "wand.and.rays.inverse")
                            Text("Pointer")
                        }
                    }.buttonStyle(.borderedProminent)
                }

            }.padding(20)
     
        }
        //.foregroundColor(transaction.pointed ? Color.black : Color.red)
        //.symbolRenderingMode(transaction.pointed ? .monochrome : .multicolor)
    }
    
}

#Preview {
    TransactionDetailView(transaction : Transaction(id: "1", date: "2023-04-02", rdate: "2023-04-03", type: "7", label: "FACTURE CARTE DU 081023 SARL GALIPY SAINT SEBA", category: "1", amount: "100.10", card: "XXXXXX XXXXX XXXX", pointed: "0", user: "1"))
    
}
