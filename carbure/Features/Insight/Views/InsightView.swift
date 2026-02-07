//
//  InsightView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI

/// Vue affichant les insights financiers sous forme de carrés (waffle chart).
/// Chaque carré représente 100€.
///
/// Responsibilities:
/// - Charger et afficher les insights via `InsightViewModel`.
/// - Afficher des carrés colorés proportionnels aux montants.
struct InsightView: View {
    // MARK: - Environment

    @EnvironmentObject private var insightViewModel: InsightViewModel

    // MARK: - Constants

    private enum Layout {
        static let squareSize: CGFloat = 24
        static let squareSpacing: CGFloat = 3
        static let squareCornerRadius: CGFloat = 4
        static let euroPerSquare: Double = 100
        static let sectionSpacing: CGFloat = 20
        static let legendSpacing: CGFloat = 8
    }

    private enum Strings {
        static let noData = NSLocalizedString("No data available", comment: "No data message")
        static let legend = NSLocalizedString("Legend", comment: "Legend title")
        static let euroPerSquare = NSLocalizedString("1 square = 100€", comment: "Euro per square explanation")
    }

    // MARK: - Computed Properties

    /// All squares to display, sorted by amount descending
    private var allSquares: [InsightSquare] {
        var squares: [InsightSquare] = []

        for insight in insightViewModel.insights.sorted(by: { $0.absoluteAmount > $1.absoluteAmount }) {
            let squareCount = Int(ceil(insight.absoluteAmount / Layout.euroPerSquare))
            for i in 0..<squareCount {
                squares.append(InsightSquare(
                    id: "\(insight.id)-\(i)",
                    insight: insight,
                    color: insightViewModel.color(for: insight)
                ))
            }
        }

        return squares
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: Layout.sectionSpacing) {
                if insightViewModel.hasInsights {
                    legendView
                    waffleChartView
                    squareExplanation
                } else if insightViewModel.isLoading {
                    loadingView
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .task {
            await insightViewModel.loadInsights()
        }
    }

    // MARK: - Waffle Chart View

    private var waffleChartView: some View {
        GeometryReader { geometry in
            let availableWidth = geometry.size.width
            let squaresPerRow = Int(availableWidth / (Layout.squareSize + Layout.squareSpacing))
            let columns = Array(repeating: GridItem(.fixed(Layout.squareSize), spacing: Layout.squareSpacing), count: max(squaresPerRow, 1))

            LazyVGrid(columns: columns, spacing: Layout.squareSpacing) {
                ForEach(allSquares) { square in
                    RoundedRectangle(cornerRadius: Layout.squareCornerRadius)
                        .fill(square.color)
                        .frame(width: Layout.squareSize, height: Layout.squareSize)
                        .accessibilityLabel("\(square.insight.name), 100€")
                }
            }
        }
        .frame(height: calculateChartHeight())
    }

    private func calculateChartHeight() -> CGFloat {
        let screenWidth = UIScreen.main.bounds.width - 32 // padding
        let squaresPerRow = Int(screenWidth / (Layout.squareSize + Layout.squareSpacing))
        let totalSquares = allSquares.count
        let rows = ceil(Double(totalSquares) / Double(max(squaresPerRow, 1)))
        return CGFloat(rows) * (Layout.squareSize + Layout.squareSpacing)
    }

    // MARK: - Legend View

    private var legendView: some View {
        VStack(alignment: .leading, spacing: Layout.legendSpacing) {
            ForEach(insightViewModel.insights.sorted(by: { $0.absoluteAmount > $1.absoluteAmount })) { insight in
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(insightViewModel.color(for: insight))
                        .frame(width: 20, height: 20)

                    Text(insight.name)
                        .font(.subheadline)
                        .foregroundColor(.primary)

                    Spacer()

                    Text(insightViewModel.formattedAbsoluteAmount(for: insight))
                        .font(.subheadline.bold())
                        .foregroundColor(.primary)

                    Text("(\(Int(ceil(insight.absoluteAmount / Layout.euroPerSquare))))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - Square Explanation

    private var squareExplanation: some View {
        HStack {
            RoundedRectangle(cornerRadius: Layout.squareCornerRadius)
                .fill(Color.gray)
                .frame(width: Layout.squareSize, height: Layout.squareSize)

            Text("= 100€")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.top, 8)
    }

    // MARK: - Empty & Loading States

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(NSLocalizedString("Loading insights...", comment: "Loading message"))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 100)
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.pie")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text(Strings.noData)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 100)
    }
}

// MARK: - Insight Square Model

struct InsightSquare: Identifiable {
    let id: String
    let insight: Insight
    let color: Color
}

// MARK: - Preview

#Preview("With Data") {
    InsightView()
        .environmentObject(InsightViewModel())
}
