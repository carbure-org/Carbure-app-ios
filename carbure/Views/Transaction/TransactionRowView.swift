//
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionRowView: View {
    
   @State var transaction : Transaction
    
    var body: some View {
        
        HStack {
            
            // Get the Category for this transaction
            let category = CarbureServer.getCategory(categoryId: transaction.category)
            
            // The Category image
            Image(systemName: category.getIcon())
                .font(.headline)
                .frame(width: 20, height: 20)
                .padding(8)
                .background(Color(uiColor: category.getColor()))
                .foregroundColor(.white)
            
            // The Label and the real transaction date
            VStack{
                Text(transaction.label)
                    .font(Font.custom("Helvetica Neue", size: 12.0))
                    .frame(maxWidth: .infinity,alignment: .leading)
                    .foregroundStyle(.gray)
                
                Text(transaction.getRealDate())
                    .font(Font.custom("Helvetica Neue Italic", size: 10.0))
                    .frame(maxWidth: .infinity,alignment:.leading)
                    .foregroundStyle(.gray)
            }
            
            // The Amount
            Text(transaction.amount+"€").font(Font.custom("Helvetica Neue", size: 12.0)).frame(alignment: .trailing)
            Spacer()
        }
        //.foregroundColor(transaction.pointed ? Color.black : Color.red)
        //.symbolRenderingMode(transaction.pointed ? .monochrome : .multicolor)
    }
}

#Preview {
        TransactionRowView(transaction : Transaction(id: "1", date: "2023-04-02", rdate: "2023-04-03", type: "7", label: "FACTURE CARTE DU 081023 SARL GALIPY SAINT SEBA", category: "3", amount: "10.10", card: "XXXXXX XXXXX XXXX", pointed: "0", user: "1"))
}
