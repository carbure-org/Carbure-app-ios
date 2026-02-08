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

    // MARK: - Private Properties

    private var streamTask: Task<Void, Never>?

    // MARK: - Public Methods

    /// Start bank synchronization with streaming logs.
    func startSync() async {
        guard !isSyncing else { return }

        // Reset state
        logLines = []
        syncState = .syncing

        addLog("Starting bank synchronization...", type: .info)

        do {
            try await streamBankSync()
            syncState = .completed
            addLog("Synchronization completed successfully!", type: .success)
        } catch {
            syncState = .failed
            addLog("Synchronization failed: \(error.localizedDescription)", type: .error)
            Logger.viewCycle.error("Bank sync failed: \(error.localizedDescription)")
        }
    }

    /// Cancel ongoing synchronization.
    func cancelSync() {
        streamTask?.cancel()
        streamTask = nil
        if isSyncing {
            syncState = .failed
            addLog("Synchronization cancelled", type: .warning)
        }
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
        let baseURL = UserDefaults.standard.string(forKey: "serverURL") ?? "http://192.168.2.2:3002/api/"
        let urlString = baseURL.hasSuffix("/") ? baseURL + "bank/sync" : baseURL + "/bank/sync"

        guard let url = URL(string: urlString) else {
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

        addLog("Connecting to bank service...", type: .info)

        // Use URLSession for streaming
        let (bytes, response) = try await URLSession.shared.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BankSyncError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw BankSyncError.serverError(statusCode: httpResponse.statusCode)
        }

        addLog("Connected. Receiving data...", type: .success)

        // Read the stream line by line
        var buffer = ""
        for try await byte in bytes {
            let char = Character(UnicodeScalar(byte))

            if char == "\n" {
                // Process complete line
                if !buffer.isEmpty {
                    processStreamLine(buffer)
                    buffer = ""
                }
            } else {
                buffer.append(char)
            }
        }

        // Process any remaining content
        if !buffer.isEmpty {
            processStreamLine(buffer)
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
