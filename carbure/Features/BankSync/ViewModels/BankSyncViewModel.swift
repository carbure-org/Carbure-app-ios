//
//  BankSyncViewModel.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import Foundation
import SwiftUI
import OSLog

/// ViewModel for bank synchronization with streaming log support.
@MainActor
final class BankSyncViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var logLines: [LogLine] = []
    @Published private(set) var syncState: SyncState = .idle

    // MARK: - Computed Properties

    var isSyncing: Bool {
        syncState == .syncing
    }

    // MARK: - Constants

    private enum Strings {
        static let starting = NSLocalizedString("Starting bank synchronization...", comment: "Sync log line")
        static let completed = NSLocalizedString("Synchronization completed successfully!", comment: "Sync log line")
        static let cancelled = NSLocalizedString("Synchronization cancelled", comment: "Sync log line")
        static let connecting = NSLocalizedString("Connecting to bank service...", comment: "Sync log line")
        static let connected = NSLocalizedString("Connected. Receiving data...", comment: "Sync log line")
        static func failed(_ reason: String) -> String {
            String(format: NSLocalizedString("Synchronization failed: %@", comment: "Sync log line"), reason)
        }
    }

    private enum Endpoint {
        static let bankSync = "bank/sync"
    }

    // MARK: - Private Properties

    private var streamTask: Task<Void, Never>?

    // MARK: - Public Methods

    /// Start bank synchronization with streaming logs.
    func startSync() async {
        guard !isSyncing else { return }

        // Reset state
        logLines = []
        syncState = .syncing

        addLog(Strings.starting, type: .info)

        // The streaming work has to live in `streamTask`, otherwise `cancelSync()`
        // has nothing to cancel and the request keeps running.
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.streamBankSync()
                self.syncState = .completed
                self.addLog(Strings.completed, type: .success)
            } catch {
                // A cancellation is reported by `cancelSync()`, not as a failure.
                guard !Task.isCancelled else { return }
                self.syncState = .failed
                self.addLog(Strings.failed(error.localizedDescription), type: .error)
                Logger.viewCycle.error("Bank sync failed: \(error.localizedDescription)")
            }
        }

        streamTask = task
        await task.value
        streamTask = nil
    }

    /// Cancel ongoing synchronization.
    func cancelSync() {
        guard isSyncing else { return }
        streamTask?.cancel()
        streamTask = nil
        syncState = .failed
        addLog(Strings.cancelled, type: .warning)
    }

    // MARK: - Private Methods

    private func addLog(_ message: String, type: LogLine.LogType = .info) {
        logLines.append(LogLine(message: message, type: type))
    }

    /// Stream bank sync data using URLSession with async bytes.
    private func streamBankSync() async throws {
        let networkService = CarbureNetworkService.shared

        guard networkService.isAuthenticated else {
            throw BankSyncError.notAuthenticated
        }

        // Build URL
        guard let url = URL(string: ServerConfiguration.baseURL + Endpoint.bankSync) else {
            throw BankSyncError.invalidURL
        }

        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        // Add auth header - access token via reflection or stored reference
        // For now, we'll make a simple request and handle auth in the service
        if let token = getAuthToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        addLog(Strings.connecting, type: .info)

        // Use URLSession for streaming
        let (bytes, response) = try await URLSession.shared.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BankSyncError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw BankSyncError.serverError(statusCode: httpResponse.statusCode)
        }

        addLog(Strings.connected, type: .success)

        // Read the stream line by line. `bytes.lines` decodes UTF-8 properly: mapping
        // each raw byte to a `Character` mangled every accented label from the bank.
        for try await line in bytes.lines {
            processStreamLine(line)
        }
    }

    /// Process a single line from the stream.
    private func processStreamLine(_ line: String) {
        let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLine.isEmpty else { return }

        // Try to parse as JSON
        if let data = trimmedLine.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            parseJsonLog(json)
        } else {
            // Plain text log
            addLog(trimmedLine, type: detectLogType(trimmedLine))
        }
    }

    /// Parse JSON log entry from stream.
    private func parseJsonLog(_ json: [String: Any]) {
        let message = json["message"] as? String ?? json["log"] as? String ?? String(describing: json)
        let level = json["level"] as? String ?? json["type"] as? String ?? "info"

        let logType: LogLine.LogType
        switch level.lowercased() {
        case "error", "err":
            logType = .error
        case "warning", "warn":
            logType = .warning
        case "success", "ok":
            logType = .success
        default:
            logType = .info
        }

        addLog(message, type: logType)
    }

    /// Detect log type from message content.
    private func detectLogType(_ message: String) -> LogLine.LogType {
        let lowercased = message.lowercased()

        if lowercased.contains("error") || lowercased.contains("failed") || lowercased.contains("erreur") {
            return .error
        } else if lowercased.contains("warning") || lowercased.contains("attention") {
            return .warning
        } else if lowercased.contains("success") || lowercased.contains("completed") || lowercased.contains("done") || lowercased.contains("ok") {
            return .success
        }

        return .info
    }

    /// Get auth token from network service.
    private func getAuthToken() -> String? {
        CarbureNetworkService.shared.currentToken
    }
}

// MARK: - Bank Sync Errors

enum BankSyncError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return NSLocalizedString("Not authenticated. Please log in again.", comment: "Not authenticated error")
        case .invalidURL:
            return NSLocalizedString("Invalid server URL.", comment: "Invalid URL error")
        case .invalidResponse:
            return NSLocalizedString("Invalid response from server.", comment: "Invalid response error")
        case .serverError(let statusCode):
            return String(format: NSLocalizedString("Server error (code %d)", comment: "Server error"), statusCode)
        }
    }
}
