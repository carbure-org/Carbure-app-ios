//
//  InsightView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

/// Vue listant les insights financiers (agrégats) sous forme de grille.
///
/// Responsibilities:
/// - Charger et afficher les insights via `InsightViewModel`.
/// - Fournir une petite vue par insight (`InsightCellView`).
struct InsightView: View {
    // MARK: - Environment
    
    @EnvironmentObject private var insightViewModel: InsightViewModel
    
    // MARK: - Constants
    
    private enum Layout {
        static let gridColumns = 2
        static let gridSpacing: CGFloat = 10
        static let cellPadding: CGFloat = 20
        static let cellCornerRadius: CGFloat = 10
        static let outerPadding: CGFloat = 5
        static let maxDisplayedInsights = 10
    }
    
    // Use centralized typography tokens: Typography.insightName, Typography.insightAmount

    // MARK: - Computed Properties
    
    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible()), count: Layout.gridColumns)
    }
    
    private var displayedInsights: [Insight] {
        Array(insightViewModel.sortedByAmount.prefix(Layout.maxDisplayedInsights))
    }
    
    // MARK: - Body
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, spacing: Layout.gridSpacing) {
                ForEach(displayedInsights) { insight in
                    InsightCellView(insight: insight)
                        .environmentObject(insightViewModel)
                }
            }
            .padding(.horizontal)
        }
        .task {
            await insightViewModel.loadInsights()
        }
    }
}

// MARK: - Insight Cell View

/// Cellule affichant un insight (nom + montant formaté).
///
/// Responsibilities:
/// - Présenter le nom et le montant et fournir des labels d'accessibilité.
struct InsightCellView: View {
    // MARK: - Properties
    
    let insight: Insight
    @EnvironmentObject private var viewModel: InsightViewModel
    
    // MARK: - Constants
    
    private enum Layout {
        static let cellPadding: CGFloat = 20
        static let cellCornerRadius: CGFloat = 10
        static let outerPadding: CGFloat = 5
    }
    
    // MARK: - Body
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(insight.name)
                    .font(Typography.insightName)
                
                Text(viewModel.formattedAmountWithSign(for: insight))
                    .font(Typography.insightAmount)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(Layout.cellPadding)
        .background(viewModel.color(for: insight))
        .cornerRadius(Layout.cellCornerRadius)
        .foregroundColor(.white)
        .padding(Layout.outerPadding)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(format: NSLocalizedString("INSIGHT_FORMAT", comment: "Insight accessibility format"), insight.name, viewModel.formattedAmountWithSign(for: insight)))
    }
}

// MARK: - Preview

#Preview("With Insights") {
    let vm = InsightViewModel()
    CarbureDataManager.shared.setPreviewInsights([
        Insight(id: 1, name: "Income", amount: 2500.0, color: "green"),
        Insight(id: 2, name: "Expenses", amount: -1800.0, color: "red"),
        Insight(id: 3, name: "Savings", amount: 700.0, color: "blue"),
        Insight(id: 4, name: "Groceries", amount: -450.0, color: "orange")
    ])
    return InsightView().environmentObject(vm)
}

#Preview("Empty State") {
    let vm = InsightViewModel(); CarbureDataManager.shared.setPreviewInsights([])
    return InsightView().environmentObject(vm)
}
