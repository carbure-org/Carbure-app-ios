//
//  NotificationsViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Notifications of the account: the channels of each kind and the alert thresholds. Each
/// change is shown at once and saved; the screen goes back to the saved settings on a failure.
@MainActor
final class NotificationsViewModel: ObservableObject {

    @Published private(set) var settings: NotificationSettings?
    @Published private(set) var isLoading = true
    @Published private(set) var loadError: String?
    /// Why the last change was not saved; the settings shown are then the saved ones.
    @Published private(set) var error: String?

    private let networkService: CarbureNetworkService

    init(networkService: CarbureNetworkService = .shared) {
        self.networkService = networkService
    }

    func load() async {
        isLoading = settings == nil
        loadError = nil
        do {
            settings = try await networkService.fetchNotificationSettings()
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    /// Turn `channel` (push or email) of `kind` on or off.
    func setChannel(kind: String, channel: String, on: Bool) async {
        await save(NotificationsUpdate(preferences: [kind: [channel: on]])) { settings in
            var channels = settings.preferences[kind] ?? NotificationChannels()
            if channel == NotificationSettings.email { channels.email = on } else { channels.push = on }
            settings.preferences[kind] = channels
        }
    }

    /// Whether the threshold of all the budgets applies, besides those of the categories.
    func setBudgetAll(_ all: Bool) async {
        await save(NotificationsUpdate(budgetAll: all)) { $0.budgetAll = all }
    }

    /// Save the `text` typed for `edit` when valid; a `nil` text removes the threshold of a category.
    /// - Returns: Whether the text was valid.
    @discardableResult
    func saveThreshold(_ edit: ThresholdEdit, text: String?) async -> Bool {
        switch edit {
        case .expense:
            guard let amount = ThresholdEdit.alertThreshold(of: text ?? "") else { return false }
            await save(NotificationsUpdate(alertThreshold: amount)) { $0.alertThreshold = Double(amount) }
        case .budget:
            guard let percent = text.flatMap(ThresholdEdit.budgetThreshold(of:)) else { return false }
            await save(NotificationsUpdate(budgetThreshold: percent)) { $0.budgetThreshold = percent }
        case .category(let category):
            guard let category, let thresholds = settings?.budgetThresholds else { return false }
            var changed = thresholds.filter { $0.category != category }
            if let text {
                guard let percent = ThresholdEdit.budgetThreshold(of: text) else { return false }
                changed.append(CategoryThreshold(category: category, threshold: percent))
            }
            await save(NotificationsUpdate(budgetThresholds: changed)) { $0.budgetThresholds = changed }
        }
        return true
    }

    private func save(_ update: NotificationsUpdate, shown: (inout NotificationSettings) -> Void) async {
        guard let saved = settings else { return }
        var changed = saved
        shown(&changed)
        settings = changed
        error = nil
        do {
            settings = try await networkService.updateNotificationSettings(update)
        } catch {
            settings = saved
            self.error = ProfileErrors.message(error)
        }
    }
}
