//
//  BudgetRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 04/11/2023.
//


import SwiftUI


struct BudgetRowView: View {
    
   @State var budget : Budget
   @State private var minValue = 0.0
    
    var body: some View {
        
        HStack {
            
            let category : Category = CarbureServer.getCategory(categoryId: budget.id)
            
            if (budget.getMax() != 0){
                // Display the flat gauge
                Gauge(value: budget.getConsummed(), in: minValue...budget.getMax()) {
                    Label(category.name + " : " + budget.progress + "%", systemImage: category.getIcon())
                        .font(Font.custom("Futura Bold", size: 12))
                        .foregroundColor(Color(uiColor: category.getColor()))
                    
                    
                } currentValueLabel: {
                    Text(budget.consummed+"€")
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                } minimumValueLabel: {
                    Text("")
                    
                } maximumValueLabel: {
                    Text(budget.max+"€")
                        .font(.caption)
                    
                }
                .gaugeStyle(.accessoryLinearCapacity)
                .tint(Color(uiColor: category.getColor()))
            } else {
                Label(category.name + " : " + budget.consummed + "€", systemImage: category.getIcon())
                    .font(Font.custom("Futura Bold", size: 12))
                    .foregroundColor(Color(uiColor: category.getColor()))
            }
            
        }
    }
}
