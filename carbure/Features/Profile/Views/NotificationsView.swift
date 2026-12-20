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
        static let on = NSLocalizedString("On", comment: "State of a switch")
        static let off = NSLocalizedString("Off", comment: "State of a switch")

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
                if !availableChannels(settings).isEmpty {
                    Section {
                        ForEach(settings.kinds, id: \.self) { kind in
                            kindRow(kind, settings: settings)
                        }
                    } footer: {
                        if settings.kinds.contains(NotificationSettings.insight) { Text(Strings.insightHelp) }
                    }
                }
                if settings.kinds.contains(NotificationSettings.expense) {
                    Section(Strings.kind(NotificationSettings.expense)) {
                        valueRow(Strings.from, value: settings.alertThreshold.map { AmountFormatter.currency($0) } ?? Strings.disabled) {
                            editing = .expense
                        }
                    }
                }
                if settings.kinds.contains(NotificationSettings.budget) {
                    Section(Strings.kind(NotificationSettings.budget)) { budgetRows(settings) }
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

    /// How the notifications are sent: each channel with its icon, and why it cannot be used, once for all the kinds.
    private func channelsNotice(_ settings: NotificationSettings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Strings.help)
                .font(Typography.footnote)
            channelLegend(NotificationSettings.push, unavailable: settings.pushAvailable ? nil : Strings.pushUnavailable)
            channelLegend(NotificationSettings.email, unavailable: emailUnavailable(settings))
        }
    }

    private func channelLegend(_ channel: String, unavailable: String?) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(channelName(channel)).font(Typography.footnote)
                if let unavailable { Text(unavailable).font(Typography.caption).foregroundStyle(.secondary) }
            }
        } icon: {
            Image(systemName: channelIcon(channel))
                .foregroundStyle(unavailable == nil ? Color.accentColor : .secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func emailUnavailable(_ settings: NotificationSettings) -> String? {
        if settings.emailAvailable { return nil }
        return settings.smtp ? Strings.noAddress : Strings.noSmtp
    }

    /// The channels the server can send on: an unavailable one is said once in the notice, not on every kind.
    private func availableChannels(_ settings: NotificationSettings) -> [String] {
        [
            settings.pushAvailable ? NotificationSettings.push : nil,
            settings.emailAvailable ? NotificationSettings.email : nil
        ].compactMap { $0 }
    }

    private func channelName(_ channel: String) -> String {
        channel == NotificationSettings.email ? Strings.email : Strings.push
    }

    private func channelIcon(_ channel: String) -> String {
        channel == NotificationSettings.email ? "envelope.fill" : "iphone"
    }

    /// A kind on one line, with a button for each channel the server can send on.
    private func kindRow(_ kind: String, settings: NotificationSettings) -> some View {
        HStack(spacing: 8) {
            Text(Strings.kind(kind))
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(availableChannels(settings), id: \.self) { channel in
                channelButton(kind, channel: channel, settings: settings)
            }
        }
    }

    private func channelButton(_ kind: String, channel: String, settings: NotificationSettings) -> some View {
        let channels = settings.preferences[kind] ?? NotificationChannels()
        let isOn = channel == NotificationSettings.email ? channels.email : channels.push
        return Button {
            Task { await viewModel.setChannel(kind: kind, channel: channel, on: !isOn) }
        } label: {
            Image(systemName: channelIcon(channel))
                .frame(width: 22, height: 22)
                .padding(8)
                .foregroundStyle(isOn ? Color.white : Color.secondary)
                .background(isOn ? Color.accentColor : Color(.tertiarySystemFill), in: Circle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(String(format: Strings.toggle, channelName(channel), Strings.kind(kind)))
        .accessibilityValue(isOn ? Strings.on : Strings.off)
        .accessibilityAddTraits(.isToggle)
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
