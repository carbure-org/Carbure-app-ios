//
//  BudgetGraphView.swift
//  carbure
//
//  Created by Ludovic Toinel on 31/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

/// Circular progress view that visualizes a single `Budget`.
///
/// This view renders a circular progress indicator with category icon, name,
/// consumed amount and budget amount. It relies on `BudgetViewModel` and
/// `CategoryViewModel` injected via `@EnvironmentObject`.
///
/// - Input: `budget` (value type) representing the budget to visualize.
/// - Environment: expects `BudgetViewModel` and `CategoryViewModel` via `.environmentObject()`.
struct BudgetGraphView: View {
    // MARK: - Properties
    
    /// Budget model to render. Must contain currency amounts and progress value.
    let budget: Budget
    /// ViewModel providing formatting and color helpers. Injected from parent.
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    /// ViewModel to resolve category metadata (name, icon, color). Injected from parent.
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    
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
    
    private enum Strings {
        static var consumed: String { NSLocalizedString("Consumed", comment: "Label for consumed amount in budget view") }
        static var budget: String { NSLocalizedString("Budget", comment: "Label for budget amount in budget view") }
    }
    
    // MARK: - Computed Properties
    
    /// Category model resolved from the budget id.
    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }
    
    /// Color associated to the category used as background and accent.
    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }
    
    /// SF Symbol name for the category icon (or fallback).
    private var categoryIcon: String {
        category.displayIcon
    }
    
    /// Progress ratio expected in the range 0..1 for drawing arc (safeguarded).
    private var progressRatio: CGFloat {
        CGFloat(min(budget.progress/100, 1.0))
    }
    
    /// Stroke color picked based on budget progress.
    private var progressColor: Color {
        budgetViewModel.progressColor(for: budget)
    }
    
    /// Formatted progress string (percentage) used in the center.
    private var formattedProgress: String {
        budgetViewModel.formattedProgress(for: budget)
    }
    
    /// Formatted consumed amount (e.g. "123.45€").
    private var formattedConsumed: String {
        budgetViewModel.formattedConsumed(for: budget)
    }
    
    /// Formatted budget amount (e.g. "500.00€").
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
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(category.name), \(formattedProgress) used")
        .accessibilityHint("Affiche la progression du budget pour la catégorie")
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
                Text(Strings.consumed)
                    .font(Typography.amountRegular)
                    .foregroundColor(.secondary)
                    
                Text(formattedConsumed)
                    .font(Typography.amountBold)
                    .foregroundColor(progressColor)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(Strings.budget)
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
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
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
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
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
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
}
