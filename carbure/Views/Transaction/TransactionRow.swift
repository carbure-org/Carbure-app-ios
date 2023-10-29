//
//  TransactionRow.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI


struct TransactionRow: View {
    
    var transaction : Transaction
    
    var body: some View {
        Button(action: {
                
        }) {
            HStack {
                let image = "star"
                
                Image(systemName: image).font(.headline)
                Text(transaction.label).font(.caption).frame(maxWidth: .infinity,alignment: .leading).foregroundStyle(.gray)
                Text(transaction.amount+"€").font(Font.custom("Helvetica Neue", size: 12.0)).frame(alignment: .trailing)
                Spacer()
            }
            //.foregroundColor(transaction.pointed ? Color.black : Color.red)
            //.symbolRenderingMode(transaction.pointed ? .monochrome : .multicolor)
        }
    }
}

#Preview {
    Group {
        TransactionRow(transaction : Transaction(id: "", date: "", rdate: "", type: "", label: "FACTURE CARTE DU 081023 SARL GALIPY SAINT SEBA", category: "", amount: "", card: "", pointed: "", user: ""))
        TransactionRow(transaction : Transaction(id: "", date: "", rdate: "", type: "", label: "FACTURE CARTE DU 081023 SARL GALIPY SAINT SEBA", category: "", amount: "", card: "", pointed: "", user: ""))
    }
}
