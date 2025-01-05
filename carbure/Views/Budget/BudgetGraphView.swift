//
//  ProgressBarView.swift
//  carbure
//
//  Created by Ludovic Toinel on 31/10/2023.
//
import SwiftUI

struct BudgetGraphView: View {
    
    @State var budget : Budget
    
    var body: some View {
        
        let max : Double = budget.budget
        let consummed : Double = budget.consummed
        let progress : Double = budget.progress
        let category : Category = CarbureServer.getCategory(categoryId: budget.id)
        
        ZStack {

            // The Cicle
            Circle()
                .stroke(lineWidth: 30.0)
                .opacity(0.4)
                .foregroundColor(Color(uiColor: .lightGray))
                .opacity(0.5)
            
            // The progress circle
            Circle()
                .trim(from: 0.0, to: CGFloat(min(progress/100, 1.0)))
                .stroke(style: StrokeStyle(lineWidth: 30.0, lineCap: .round, lineJoin: .round))
                .foregroundColor(Color(uiColor: getGraphColor(value: progress)))
                .rotationEffect(Angle(degrees: 270.0))
                
            // The information in the middle
            VStack{
                
                // The Category of transaction
                Image(systemName: category.getIcon())
                    .font(.title)
                    .frame(width: 30, height: 30)
                    .padding(8)
                
                // The category name
                Text(category.name)
                    .font(Font.custom("Futura", size: 16))
                
                // The buget consummed
                Text(String(format: "%.0f %%", progress))
                    .font(Font.custom("Futura Bold", size: 16))
                    .padding(10)
                
                HStack {
                    
                    // The total amount in euros
                    Text(String(format: "%.0f €", consummed))
                        .font(Font.custom("Futura Bold", size: 12))
                    
                    // The initial budget
                    Text(" / " + String(format: "%.0f €", max))
                        .font(Font.custom("Futura", size: 10))
                }
     
            }
            .foregroundColor(Color(uiColor: category.getColor()))
           
        } .padding(20)
        
    }
    
    /**
     * Compute the graph color regarding the progression
     */
    func getGraphColor(value: Double) -> UIColor{
        var color : UIColor = UIColor.green
        
        if value > 90 && value <= 100 {
            color = UIColor.orange
        } else if  value > 100 {
            color = UIColor.red
        }
        return color
    }
}

#Preview {
    
    // A fake budget
    let budget = Budget(id: 1, name: "Test", budget: 1000, consummed: 100, progress: 0.1)
    BudgetGraphView(budget: budget)
    
}

