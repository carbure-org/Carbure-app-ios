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
            
            if (category.type == "DEBIT"){
                
                // Display the flat gauge
                Gauge(value: budget.getConsummed(), in: minValue...budget.getMax()) {
                    Label(category.name, systemImage: category.getIcon())
                        .font(Font.custom("Futura Bold", size: 13))
                        .foregroundColor(Color(uiColor: category.getColor()))
                    
                } currentValueLabel: {
                    Text(budget.consummed+"€")
                    
                } minimumValueLabel: {
                    Text("")
                    
                } maximumValueLabel: {
                    Text(budget.max+"€")
                        .font(.caption)
                    
                }
                .gaugeStyle(.accessoryLinearCapacity)
            }
        }
    }
}
