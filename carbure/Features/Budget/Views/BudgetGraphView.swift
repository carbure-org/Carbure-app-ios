//
//  BudgetGraphView.swift
//  carbure
//
//  Created by Ludovic Toinel on 31/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct BudgetGraphView: View {
    
    // MARK: - Properties
    
    let budget: Budget
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    
    // MARK: - Constants
    
    private enum GraphMetrics {
        static let circleLineWidth: CGFloat = 30.0
        static let backgroundOpacity: Double = 0.5
        static let backgroundLightOpacity: Double = 0.4
        static let rotationDegrees: Double = 270.0
        static let padding: CGFloat = 20
        static let iconSize: CGFloat = 40
        static let iconPadding: CGFloat = 8
        static let progressPadding: CGFloat = 10
    }
    
    private enum ProgressThresholds {
        static let warning: Double = 0.90
        static let danger: Double = 1.00
    }
    
    private enum Typography {
        static let categoryName = Font.custom("Futura", size: 16)
        static let progressBold = Font.custom("Futura Bold", size: 16)
        static let amountBold = Font.custom("Futura Bold", size: 12)
        static let amountRegular = Font.custom("Futura", size: 12)
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }
    
    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }
    
    private var categoryIcon: String {
        category.displayIcon
    }
    
    private var progressRatio: CGFloat {
        CGFloat(min(budget.progress/100, 1.0))
    }
    
    private var progressColor: Color {
        budgetViewModel.progressColor(for: budget)
    }
    
    private var formattedProgress: String {
        budgetViewModel.formattedProgress(for: budget)
    }
    
    private var formattedConsumed: String {
        budgetViewModel.formattedConsumed(for: budget)
    }
    
    private var formattedBudget: String {
        budgetViewModel.formattedBudget(for: budget)
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack {
            progressCircle
            
            amountInfo
        }
        .padding(GraphMetrics.padding)
        .task {
            await categoryViewModel.loadCategories()
        }
    }
    
    // MARK: - View Components
    
    private var progressCircle: some View {
        ZStack {
            backgroundCircle
            progressArc
            categoryInfo
        }
    }
    
    private var backgroundCircle: some View {
        Circle()
            .stroke(
                categoryColor.opacity(GraphMetrics.backgroundOpacity),
                lineWidth: GraphMetrics.circleLineWidth
            )
    }
    
    private var progressArc: some View {
        Circle()
            .trim(from: 0, to: progressRatio)
            .stroke(
                progressColor,
                style: StrokeStyle(
                    lineWidth: GraphMetrics.circleLineWidth,
                    lineCap: .round
                )
            )
            .overlay(
                Circle()
                    .trim(from: 0, to: progressRatio)
                    .stroke(
                        Color.white.opacity(GraphMetrics.backgroundLightOpacity),
                        style: StrokeStyle(
                            lineWidth: 4,
                            lineCap: .round,

                        )
                    )
            )
            .rotationEffect(.degrees(GraphMetrics.rotationDegrees))
            .animation(.easeInOut, value: progressRatio)
    }
    
    private var centerIcon: some View {
        Image(systemName: categoryIcon)
            .resizable()
            .scaledToFit()
            .frame(width: GraphMetrics.iconSize, height: GraphMetrics.iconSize)
            .foregroundColor(categoryColor)
            .padding(GraphMetrics.iconPadding)
    }
    
    private var categoryInfo: some View {
        VStack {
            
            centerIcon
            
            Text(category.name)
                .font(Typography.categoryName)
                .foregroundColor(categoryColor)
            
            Text(formattedProgress)
                .font(Typography.progressBold)
                .foregroundColor(progressColor)
        }
        .padding(.horizontal, GraphMetrics.progressPadding)
    }
    
    private var amountInfo: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Consumed")
                    .font(Typography.amountRegular)
                    .foregroundColor(.secondary)
                
                Text(formattedConsumed)
                    .font(Typography.amountBold)
                    .foregroundColor(progressColor)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("Budget")
                    .font(Typography.amountRegular)
                    .foregroundColor(.secondary)
                
                Text(formattedBudget)
                    .font(Typography.amountBold)
                    .foregroundColor(categoryColor)
            }
        }
        .padding(.horizontal, GraphMetrics.progressPadding)
    }
}

// MARK: - Preview

#Preview("Normal Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 1,
            name: "Groceries",
            budget: 500,
            consummed: 350,
            progress: 0.70
        )
    )
}

#Preview("Warning Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 2,
            name: "Transport",
            budget: 200,
            consummed: 185,
            progress: 0.925
        )
    )
}

#Preview("Exceeded Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 3,
            name: "Entertainment",
            budget: 150,
            consummed: 200,
            progress: 1.33
        )
    )
}
