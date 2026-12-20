//
//  DataChanges.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

// MARK: - Data Kind

/// Kinds of household data with a change marker on the server (Carbure ≥ 1.11): each
/// write bumps the version of the kinds it changed.
enum DataKind: String, CaseIterable, Sendable {
    case transactions
    case accounts
    case categories
    case budgets
    case insights
    case settings
    case tags
}

// MARK: - Change Report

/// Change markers of one response of the API.
///
/// Every authenticated response carries the version of each kind
/// (`X-Carbure-Changes: budgets=97, transactions=1835`), and a write names the kinds it
/// bumped (`X-Carbure-Changed: budgets`). Older servers send neither.
struct DataChangeReport: Equatable, Sendable {

    // MARK: - Constants

    static let versionsHeader = "X-Carbure-Changes"
    static let changedHeader = "X-Carbure-Changed"

    private enum Format {
        static let separator: Character = ","
        static let assignment: Character = "="
    }

    // MARK: - Properties

    /// Version of each kind; a kind never written has the version 0.
    let versions: [DataKind: Int]
    /// Kinds bumped by the request itself (a write of the app).
    let changed: Set<DataKind>

    // MARK: - Initialization

    init(versions: [DataKind: Int], changed: Set<DataKind> = []) {
        self.versions = versions
        self.changed = changed
    }

    /// The markers of `response`, `nil` when it carries no version (older server, stream).
    init?(response: HTTPURLResponse) {
        guard let header = response.value(forHTTPHeaderField: Self.versionsHeader) else { return nil }
        let versions = Self.versions(in: header)
        guard !versions.isEmpty else { return nil }
        let changed = response.value(forHTTPHeaderField: Self.changedHeader).map(Self.kinds) ?? []
        self.init(versions: versions, changed: changed)
    }

    // MARK: - Parsing

    /// Versions of `X-Carbure-Changes`; unknown kinds and malformed items are skipped.
    static func versions(in header: String) -> [DataKind: Int] {
        header.split(separator: Format.separator).reduce(into: [:]) { versions, item in
            let pair = item.split(separator: Format.assignment, maxSplits: 1)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard pair.count == 2, let kind = DataKind(rawValue: pair[0]), let version = Int(pair[1]) else { return }
            versions[kind] = version
        }
    }

    /// Kinds of `X-Carbure-Changed`; unknown kinds are skipped.
    static func kinds(in header: String) -> Set<DataKind> {
        Set(header.split(separator: Format.separator).compactMap {
            DataKind(rawValue: $0.trimmingCharacters(in: .whitespaces))
        })
    }
}

// MARK: - Known Versions

/// Versions of the data the app loaded, compared with those of each response.
struct DataVersions {

    // MARK: - Properties

    private(set) var known: [DataKind: Int] = [:]

    // MARK: - Methods

    /// Take the markers of a response.
    ///
    /// - A kind seen for the first time gives the version of the data being loaded.
    /// - A kind bumped by exactly one by the app's own write needs no reload.
    /// - An older version, from a response that arrived late, is ignored.
    /// - Returns: The kinds changed by someone else since they were loaded.
    mutating func receive(_ report: DataChangeReport) -> Set<DataKind> {
        var moved = Set<DataKind>()
        for (kind, version) in report.versions {
            guard let knownVersion = known[kind] else {
                known[kind] = version
                continue
            }
            guard version > knownVersion else { continue }
            let ownWrite = report.changed.contains(kind) && version == knownVersion + 1
            if !ownWrite { moved.insert(kind) }
            known[kind] = version
        }
        return moved
    }

    /// Forget the versions of the ended session.
    mutating func reset() {
        known = [:]
    }
}

// MARK: - Dataset

/// Data loaded by the screens, each reloaded when a kind it is computed from moves.
enum Dataset: String, CaseIterable, Sendable {
    case categories
    case budgets
    case subBudgets = "sub-budgets"
    case transactions
    case insights
    case trends

    /// Kinds of data the dataset shows: the insights and the trends are computed from
    /// the transactions and the budgets.
    var kinds: Set<DataKind> {
        switch self {
        case .categories: [.categories]
        case .budgets, .subBudgets: [.budgets, .transactions, .categories]
        case .transactions: [.transactions, .categories]
        case .insights: [.insights, .transactions, .budgets]
        case .trends: [.transactions, .budgets, .categories]
        }
    }

    /// Datasets to reload when `kinds` moved, the categories first (the other screens
    /// show their names and icons).
    static func affected(by kinds: Set<DataKind>) -> [Dataset] {
        allCases.filter { !$0.kinds.isDisjoint(with: kinds) }
    }
}
