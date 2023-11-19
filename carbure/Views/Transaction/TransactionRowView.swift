//
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionRowView: View {
    
   @Binding var transaction : Transaction
    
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
                    .lineLimit(2)
                    .truncationMode(.tail)
                
                Text(transaction.getRealDateFormatted())
                    .font(Font.custom("Helvetica Neue Italic", size: 10.0))
                    .frame(maxWidth: .infinity,alignment:.leading)
                    .foregroundStyle(.gray)
            }
            
            // The Amount
            Text(transaction.amount+"€").font(Font.custom("Helvetica Neue Bold", size: 12.0)).frame(alignment: .trailing)
            
            Spacer()
        }

    }
}

