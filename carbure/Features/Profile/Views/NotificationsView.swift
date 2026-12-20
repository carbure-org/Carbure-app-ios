//
//  NotificationsView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// Notifications of the account: push and email of each kind, and the alert thresholds.
struct NotificationsView: View {

    // MARK: - Properties

    @StateObject private var viewModel = NotificationsViewModel()
    @State private var editing: ThresholdEdit?

    // MARK: - Constants

    enum Strings {
        static let title = NSLocalizedString("Notifications", comment: "Notifications section of My profile")
        static let help = NSLocalizedString(
            "Choose how to receive each notification: push on the mobile app (iOS, Android), email to the address of your profile.",
            comment: "Notifications help"
        )
        static let push = NSLocalizedString("Mobile app push", comment: "Push channel of the notifications")
        static let email = NSLocalizedString("Email", comment: "Email channel of the notifications")
        static let toggle = NSLocalizedString("%1$@: %2$@", comment: "Channel and kind of a notification switch")
        static let pushUnavailable = NSLocalizedString(
            "Push unavailable: the administrator has not configured the push notification service.",
            comment: "Push notifications unavailable"
        )
        static let noSmtp = NSLocalizedString(
            "Email unavailable: no SMTP server is configured by the administrator.",
            comment: "Email notifications unavailable, no SMTP"
        )
        static let noAddress = NSLocalizedString(
            "Email unavailable: add an email address to your profile.",
            comment: "Email notifications unavailable, no address"
        )
        static let insightHelp = NSLocalizedString(
            "The amounts are set with the bell of each card of the Insights tab.",
            comment: "Insight notifications help"
        )
        static let from = NSLocalizedString("From", comment: "Large expense alert threshold")
        static let disabled = NSLocalizedString("Disabled", comment: "Large expense alert disabled")
        static let alertAt = NSLocalizedString("Alert at", comment: "Budget alert threshold")
        static let all = NSLocalizedString("All the budgets", comment: "Budget alert threshold of all the budgets")
        static let addCategory = NSLocalizedString("Add a threshold for a category", comment: "Add a budget alert threshold of a category")
        static let delete = NSLocalizedString("Delete", comment: "Delete button")

        static func kind(_ kind: String) -> String {
            switch kind {
            case "sync": NSLocalizedString("Result of a bank synchronization", comment: "Notification kind sync")
            case "rule": NSLocalizedString("New transaction of a \"Notify\" rule", comment: "Notification kind rule")
            case NotificationSettings.expense: NSLocalizedString("Large expense", comment: "Notification kind expense")
            case NotificationSettings.budget: NSLocalizedString("Budget exceeded", comment: "Notification kind budget")
            case NotificationSettings.insight: NSLocalizedString("Insight alert", comment: "Notification kind insight")
            case "scam": NSLocalizedString("Label reported as a scam", comment: "Notification kind scam")
            default: NSLocalizedString("Account balance", comment: "Notification kind balance")
            }
        }
    }

    // MARK: - Body

    var body: some View {
        content
            .navigationTitle(Strings.title)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
            .sheet(item: $editing) { edit in
                if let settings = viewModel.settings {
                    ThresholdEditor(edit: edit, settings: settings) { target, text in
                        await viewModel.saveThreshold(target, text: text)
                    }
                }
            }
    }

    // MARK: - View Components

    @ViewBuilder
    private var content: some View {
        if let settings = viewModel.settings {
            List {
                Section {
                    channelsNotice(settings)
                } footer: {
                    ProfileResultText(message: viewModel.error, failed: true)
                }
                ForEach(settings.kinds, id: \.self) { kind in
                    kindSection(kind, settings: settings)
                }
            }
            .listStyle(.insetGrouped)
            .refreshable { await viewModel.load() }
        } else if viewModel.isLoading {
            ProgressView()
        } else {
            ContentUnavailableView(Strings.title, systemImage: "bell.slash", description: Text(viewModel.loadError ?? ""))
        }
    }

    /// How the notifications are sent, and the channels the server cannot use, once for all the kinds.
    private func channelsNotice(_ settings: NotificationSettings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Strings.help)
            if !settings.pushAvailable { Text(Strings.pushUnavailable).foregroundStyle(.secondary) }
            if let emailUnavailable = emailUnavailable(settings) { Text(emailUnavailable).foregroundStyle(.secondary) }
        }
        .font(Typography.footnote)
    }

    private func emailUnavailable(_ settings: NotificationSettings) -> String? {
        if settings.emailAvailable { return nil }
        return settings.smtp ? Strings.noAddress : Strings.noSmtp
    }

    private func kindSection(_ kind: String, settings: NotificationSettings) -> some View {
        Section {
            channelToggle(kind, channel: NotificationSettings.push, available: settings.pushAvailable, settings: settings)
            channelToggle(kind, channel: NotificationSettings.email, available: settings.emailAvailable, settings: settings)
            if kind == NotificationSettings.expense {
                valueRow(Strings.from, value: settings.alertThreshold.map { AmountFormatter.currency($0) } ?? Strings.disabled) {
                    editing = .expense
                }
            }
            if kind == NotificationSettings.budget { budgetRows(settings) }
        } header: {
            Text(Strings.kind(kind))
        } footer: {
            if kind == NotificationSettings.insight { Text(Strings.insightHelp) }
        }
    }

    private func channelToggle(_ kind: String, channel: String, available: Bool, settings: NotificationSettings) -> some View {
        let channels = settings.preferences[kind] ?? NotificationChannels()
        let isOn = channel == NotificationSettings.email ? channels.email : channels.push
        let name = channel == NotificationSettings.email ? Strings.email : Strings.push
        return Toggle(name, isOn: Binding(
            get: { available && isOn },
            set: { on in Task { await viewModel.setChannel(kind: kind, channel: channel, on: on) } }
        ))
        .disabled(!available)
        .accessibilityLabel(String(format: Strings.toggle, name, Strings.kind(kind)))
    }

    @ViewBuilder
    private func budgetRows(_ settings: NotificationSettings) -> some View {
        if let all = settings.budgetAll, settings.hasCategoryThresholds {
            Toggle(Strings.all, isOn: Binding(get: { all }, set: { on in Task { await viewModel.setBudgetAll(on) } }))
        }
        if settings.budgetAll ?? true {
            valueRow(Strings.alertAt, value: AmountFormatter.percent(Double(settings.budgetThreshold))) { editing = .budget }
        }
        ForEach(settings.budgetThresholds ?? [], id: \.category) { threshold in
            valueRow(settings.budgetName(threshold.category), value: AmountFormatter.percent(Double(threshold.threshold))) {
                editing = .category(threshold.category)
            }
            .swipeActions {
                Button(Strings.delete, role: .destructive) {
                    Task { await viewModel.saveThreshold(.category(threshold.category), text: nil) }
                }
            }
        }
        if settings.hasCategoryThresholds, !settings.budgetsWithoutThreshold.isEmpty {
            Button(Strings.addCategory, systemImage: "plus") { editing = .category(nil) }
        }
    }

    private func valueRow(_ title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            LabeledContent(title, value: value)
        }
        .foregroundStyle(.primary)
    }
}

/// Typing a threshold: the amount of a large expense, or the percentage of a budget, of a
/// category chosen when it has none yet.
private struct ThresholdEditor: View {

    let edit: ThresholdEdit
    let settings: NotificationSettings
    /// Saves the text typed for a threshold, `nil` removing the one of a category; false when not valid.
    let save: (ThresholdEdit, String?) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var category: Int?
    @State private var invalid = false

    private enum Strings {
        static let from = NSLocalizedString("From", comment: "Large expense alert threshold")
        static let alertAt = NSLocalizedString("Alert at", comment: "Budget alert threshold")
        static let category = NSLocalizedString("Category", comment: "Category of a budget alert threshold")
        static let alertHelp = NSLocalizedString(
            "Any new expense of at least this amount. Empty: disabled.",
            comment: "Large expense alert threshold help"
        )
        static let budgetHelp = NSLocalizedString(
            "One alert a month per budget when its spending (sub-categories included) reaches this percentage, from 50 to 200 % (100 % = budget reached).",
            comment: "Budget alert threshold help"
        )
        static let alertInvalid = NSLocalizedString(
            "Type a positive amount, or leave empty to disable.",
            comment: "Large expense alert threshold invalid"
        )
        static let budgetInvalid = NSLocalizedString("Type a whole number from 50 to 200.", comment: "Budget alert threshold invalid")
        static let save = NSLocalizedString("Save", comment: "Save button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let delete = NSLocalizedString("Delete", comment: "Delete button")
    }

    private var isExpense: Bool { edit == .expense }

    var body: some View {
        NavigationStack {
            Form {
                if case .category(nil) = edit {
                    Picker(Strings.category, selection: $category) {
                        ForEach(settings.budgetsWithoutThreshold) { budget in
                            Text(budget.name).tag(Optional(budget.id))
                        }
                    }
                }
                Section {
                    TextField(isExpense ? Strings.from : Strings.alertAt, text: $text)
                        .keyboardType(isExpense ? .decimalPad : .numberPad)
                } footer: {
                    VStack(alignment: .leading) {
                        if invalid { Text(isExpense ? Strings.alertInvalid : Strings.budgetInvalid).foregroundStyle(.red) }
                        Text(isExpense ? Strings.alertHelp : Strings.budgetHelp)
                    }
                }
                if case .category(let existing?) = edit {
                    Button(Strings.delete, role: .destructive) { submit(nil, category: existing) }
                }
            }
            .navigationTitle(isExpense ? Strings.from : Strings.alertAt)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(Strings.cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Strings.save) { submit(text, category: category) }
                        .disabled(category == nil)
                }
            }
            .onAppear(perform: start)
        }
        .presentationDetents([.medium, .large])
    }

    private func start() {
        switch edit {
        case .expense:
            text = settings.alertThreshold.map { $0.formatted(.number.grouping(.never)) } ?? ""
            category = 0
        case .budget:
            text = String(settings.budgetThreshold)
            category = 0
        case .category(let existing):
            category = existing ?? settings.budgetsWithoutThreshold.first?.id
            text = String(settings.budgetThresholds?.first { $0.category == existing }?.threshold ?? settings.budgetThreshold)
        }
    }

    private func submit(_ text: String?, category: Int?) {
        let target: ThresholdEdit = if case .category = edit { .category(category) } else { edit }
        Task {
            if await save(target, text) {
                dismiss()
            } else {
                invalid = true
            }
        }
    }
}
