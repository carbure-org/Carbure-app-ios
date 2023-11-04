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
            
            // Display the flat gauge
            Gauge(value: budget.getConsummed(), in: minValue...budget.getMax()) {
                Label(category.name, systemImage: category.getIcon())
            } currentValueLabel: {
                Text(budget.consummed+"€")
            } minimumValueLabel: {
                Text("0")
            } maximumValueLabel: {
                Text(budget.max+"€")
            }

        }
    }
}
