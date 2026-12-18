//
//  BankSyncView.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import SwiftUI
import OSLog

/// View displaying real-time bank synchronization logs.
struct BankSyncView: View {

    // MARK: - State

    @StateObject private var viewModel = BankSyncViewModel()
    @Environment(\.dismiss) private var dismiss

    // MARK: - Constants

    private enum Layout {
        static let logPadding: CGFloat = 12
        static let buttonContentSpacing: CGFloat = 10
        static let logCornerRadius: CGFloat = 12
    }

    private enum Strings {
        static let title = NSLocalizedString("Bank Sync", comment: "Bank sync title")
        static let startSync = NSLocalizedString("Start Sync", comment: "Start sync button")
        static let ready = NSLocalizedString("Ready", comment: "Sync status before a sync is started")
        static let syncing = NSLocalizedString("Syncing...", comment: "Syncing status")
        static let completed = NSLocalizedString("Sync completed", comment: "Sync completed message")
        static let failed = NSLocalizedString("Sync failed", comment: "Sync failed message")
        static let waitingToStart = NSLocalizedString("Press Start to synchronize with your bank", comment: "Waiting message")
        static let console = NSLocalizedString("Console", comment: "Sync log console header")
        static let startSyncHint = NSLocalizedString("Downloads the new transactions of your bank accounts", comment: "Start sync button accessibility hint")
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 16) {
            logContainer
            syncButton
        }
        .padding()
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            // Leaving the screen must stop the streaming request, not leave it running.
            viewModel.cancelSync()
        }
    }

    // MARK: - Log Container

    private var logContainer: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Image(systemName: "terminal.fill")
                    .foregroundColor(.green)
                Text(Strings.console)
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                statusBadge
            }
            .padding(.horizontal, Layout.logPadding)
            .padding(.vertical, 10)
            .background(Color(.systemGray5))

            // Log content
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        if viewModel.logLines.isEmpty {
                            Text(Strings.waitingToStart)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(Layout.logPadding)
                        } else {
                            ForEach(Array(viewModel.logLines.enumerated()), id: \.offset) { index, line in
                                logLineView(line, index: index)
                            }
                        }
                    }
                    .padding(Layout.logPadding)
                }
                .onChange(of: viewModel.logLines.count) { _, _ in
                    // Auto-scroll to bottom
                    if let lastIndex = viewModel.logLines.indices.last {
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo(lastIndex, anchor: .bottom)
                        }
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .background(Color(.systemBackground))
        }
        .clipShape(RoundedRectangle(cornerRadius: Layout.logCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Layout.logCornerRadius)
                .strokeBorder(Color(.systemGray4), lineWidth: 1)
        )
    }

    private func logLineView(_ line: LogLine, index: Int) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(line.timestamp)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)

            Image(systemName: line.icon)
                .font(.caption)
                .foregroundColor(line.color)
                .frame(width: 14)

            Text(line.message)
                .font(.system(.body, design: .monospaced))
                .foregroundColor(line.color)
        }
        .id(index)
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            if viewModel.isSyncing {
                ProgressView()
                    .scaleEffect(0.7)
            }

            Text(statusText)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(statusColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(statusColor.opacity(0.15))
        .clipShape(Capsule())
    }

    private var statusText: String {
        switch viewModel.syncState {
        case .idle: return Strings.ready
        case .syncing: return Strings.syncing
        case .completed: return Strings.completed
        case .failed: return Strings.failed
        }
    }

    private var statusColor: Color {
        switch viewModel.syncState {
        case .idle: return .secondary
        case .syncing: return .blue
        case .completed: return .green
        case .failed: return .red
        }
    }

    // MARK: - Sync Button

    private var syncButton: some View {
        Button {
            Task { await viewModel.startSync() }
        } label: {
            HStack(spacing: Layout.buttonContentSpacing) {
                if viewModel.isSyncing {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: SystemImage.sync)
                }
                Text(viewModel.isSyncing ? Strings.syncing : Strings.startSync)
            }
        }
        .buttonStyle(.glassAction(tint: viewModel.isSyncing ? .gray : .blue))
        .disabled(viewModel.isSyncing)
        .accessibilityHint(Strings.startSyncHint)
    }
}

// MARK: - Log Line Model

struct LogLine: Identifiable {
    let id = UUID()
    let timestamp: String
    let message: String
    let type: LogType

    enum LogType {
        case info
        case success
        case warning
        case error
    }

    var icon: String {
        switch type {
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.circle.fill"
        }
    }

    var color: Color {
        switch type {
        case .info: return .primary
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }

    init(message: String, type: LogType = .info) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        self.timestamp = formatter.string(from: Date())
        self.message = message
        self.type = type
    }
}

// MARK: - Sync State

enum SyncState {
    case idle
    case syncing
    case completed
    case failed
}

// MARK: - Preview

#Preview {
    NavigationStack {
        BankSyncView()
    }
}
