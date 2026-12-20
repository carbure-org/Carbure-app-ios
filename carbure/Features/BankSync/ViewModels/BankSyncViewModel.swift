//
//  BankSyncViewModel.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import Foundation
import OSLog

/// Bank synchronization: streams the progress of `GET bank/sync` and tells whether every
/// account was synchronized.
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
        static let accountsFailed = NSLocalizedString("Synchronization finished with errors", comment: "Sync log line: some accounts failed")
        static let interrupted = NSLocalizedString("Synchronization ended before completing", comment: "Sync log line: the stream closed early")
        static func failed(_ reason: String) -> String {
            String(format: NSLocalizedString("Synchronization failed: %@", comment: "Sync log line"), reason)
        }
    }

    /// Messages of the `GET bank/sync` event stream: fixed English texts of the server
    /// (since 1.0.0), one per Server-Sent Event.
    private enum StreamFormat {
        static let dataPrefix = "data:"
        static let commentPrefix = ":"
        /// The synchronization of an account failed.
        static let accountError = "Error syncing "
        /// Another synchronization runs: this one did nothing.
        static let alreadyRunning = "Synchronization already in progress"
        /// Last event of a synchronization that ran to its end.
        static let complete = "Synchronization complete"
        /// Steps that need the user's attention without failing the synchronization.
        static let warningPrefixes = ["Coming failed", "Bank message", "Waiting for a validation", alreadyRunning]
        /// Steps that succeeded.
        static let successPrefixes = ["Done ", complete]
    }

    /// What the stream told about the synchronization.
    private struct Outcome {
        var failedAccounts = 0
        var isComplete = false
        var alreadyRunning = false
    }

    private enum Endpoint {
        static let bankSync = "bank/sync"
    }

    // MARK: - Private Properties

    private let networkService: CarbureNetworkService
    /// Session of the streaming request: `URLSession.shared` in the app.
    private let session: URLSession
    private var streamTask: Task<Void, Never>?
    private var outcome = Outcome()

    // MARK: - Initialization

    init(networkService: CarbureNetworkService = .shared, session: URLSession = .shared) {
        self.networkService = networkService
        self.session = session
    }

    // MARK: - Public Methods

    /// Start bank synchronization with streaming logs.
    func startSync() async {
        guard !isSyncing else { return }

        logLines = []
        outcome = Outcome()
        syncState = .syncing

        addLog(Strings.starting, type: .info)

        // The streaming work has to live in `streamTask`, otherwise `cancelSync()`
        // has nothing to cancel and the request keeps running.
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.streamBankSync()
                self.finish()
            } catch {
                // A cancellation is reported by `cancelSync()`, not as a failure.
                guard !Task.isCancelled else { return }
                self.syncState = .failed
                self.addLog(Strings.failed(error.localizedDescription), type: .error)
                Logger.app.error("Bank sync failed: \(error.localizedDescription)")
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

    /// The synchronization succeeded only when the server completed it with no failed
    /// account; a stream merely closing says nothing.
    private func finish() {
        if outcome.isComplete && outcome.failedAccounts == 0 {
            syncState = .completed
            addLog(Strings.completed, type: .success)
        } else {
            syncState = .failed
            // Another synchronization runs: its warning line already says so
            guard !outcome.alreadyRunning else { return }
            addLog(outcome.failedAccounts > 0 ? Strings.accountsFailed : Strings.interrupted, type: .error)
        }
    }

    private func addLog(_ message: String, type: LogLine.LogType = .info) {
        logLines.append(LogLine(message: message, type: type))
    }

    /// Stream bank sync data using URLSession with async bytes.
    private func streamBankSync() async throws {
        guard networkService.isAuthenticated else {
            throw BankSyncError.notAuthenticated
        }

        guard let url = URL(string: networkService.baseURL + Endpoint.bankSync) else {
            throw BankSyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        if let token = networkService.currentToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        addLog(Strings.connecting, type: .info)

        let (bytes, response) = try await session.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BankSyncError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == ServerError.Status.forbidden {
                // The JSON error of the API, on one line, says whether the account is read-only
                var body = ""
                for try await line in bytes.lines { body += line }
                let error = ServerError(response: httpResponse, data: Data(body.utf8))
                if let error, error.isReadOnly {
                    UserAccess.report(error)
                    throw BankSyncError.readOnly
                }
            }
            throw BankSyncError.serverError(statusCode: httpResponse.statusCode)
        }

        addLog(Strings.connected, type: .success)

        // Read the stream line by line. `bytes.lines` decodes UTF-8 properly: mapping
        // each raw byte to a `Character` mangled every accented label from the bank.
        for try await line in bytes.lines {
            processStreamLine(line)
        }
    }

    /// Process a single line from the stream: a Server-Sent Event (`data: <message>`), a
    /// comment (`: heartbeat`, sent while woob runs) or, from an older server, a plain line.
    private func processStreamLine(_ line: String) {
        var message = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, !message.hasPrefix(StreamFormat.commentPrefix) else { return }
        if message.hasPrefix(StreamFormat.dataPrefix) {
            message = String(message.dropFirst(StreamFormat.dataPrefix.count)).trimmingCharacters(in: .whitespaces)
            guard !message.isEmpty else { return }
        }
        record(message)
        addLog(message, type: Self.logType(of: message))
    }

    private func record(_ message: String) {
        if message.hasPrefix(StreamFormat.accountError) {
            outcome.failedAccounts += 1
        } else if message.hasPrefix(StreamFormat.complete) {
            outcome.isComplete = true
        } else if message.hasPrefix(StreamFormat.alreadyRunning) {
            outcome.alreadyRunning = true
        }
    }

    /// How a message of the server is shown, from its fixed prefix.
    static func logType(of message: String) -> LogLine.LogType {
        if message.hasPrefix(StreamFormat.accountError) {
            return .error
        } else if StreamFormat.warningPrefixes.contains(where: message.hasPrefix) {
            return .warning
        } else if StreamFormat.successPrefixes.contains(where: message.hasPrefix) {
            return .success
        }
        return .info
    }
}

// MARK: - Bank Sync Errors

enum BankSyncError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int)
    case readOnly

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
        case .readOnly:
            return NSLocalizedString("Your account is read-only: ask an administrator to change your role", comment: "Bank sync refused to a read-only member")
        }
    }
}
