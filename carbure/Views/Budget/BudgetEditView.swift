//
//  BudgetEditView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/01/2025.
//
import SwiftUI

struct BudgetEditView: View {
    
    @Binding var showPopup: Bool
    @Binding var budget: Budget
    @Binding var date: Date
    
    // On stocke la chaîne de caractères pour la saisie du champ texte.
    @State private var textValue: String
    
    init(showPopup: Binding<Bool>, budget: Binding<Budget>, date: Binding<Date>) {
        self._showPopup = showPopup
        self._budget = budget
        self._date = date
        self._textValue = State(initialValue: String(budget.wrappedValue.budget))
    }

    var body: some View {
        // ZStack pour superposer un arrière-plan translucide
        ZStack {

            // Le contenu de la popup
            VStack(spacing: 16) {
                Text("New Budget")
                    .font(.headline)
                
                TextField("0.0", text: $textValue)
                    .padding()
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(8)
                    .keyboardType(.decimalPad)
                
                HStack {
                    Button("Cancel") {
                        showPopup = false
                    }
                    Spacer()
                    Button("Apply") {
                        if let val = Double(textValue.replacingOccurrences(of: ",", with: ".")) {
                            budget.budget = val
                        }
                        CarbureServer.createBudget(budget: budget, date: date)
                        showPopup = false
                    }
                }
                .padding(.horizontal)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(12)
            .padding(40)
            .shadow(radius: 10)
        }
    }
}
