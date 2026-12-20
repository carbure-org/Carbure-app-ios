//
//  DevicesView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// My devices: the mobile apps and the web browsers signed in with the account, removed
/// after a confirmation, except this device.
struct DevicesView: View {

    // MARK: - Properties

    @StateObject private var viewModel = DevicesViewModel()
    @State private var deviceToDelete: MobileDevice?
    @State private var browserToDelete: WebBrowser?

    // MARK: - Constants

    private enum Strings {
        static let title = NSLocalizedString("My devices", comment: "Devices section of My profile")
        static let mobile = NSLocalizedString("Mobile apps", comment: "Mobile apps of the account")
        static let noDevice = NSLocalizedString("No registered device (log in from the mobile app)", comment: "No mobile device")
        static let unnamed = NSLocalizedString("Unnamed device", comment: "Device without a name")
        static let current = NSLocalizedString("This device", comment: "The device of this app")
        static let appVersion = NSLocalizedString("app %@", comment: "Version of the app of a device")
        static let lastUsed = NSLocalizedString("Last used: %@", comment: "Last use of a device")
        static let noPush = NSLocalizedString(
            "Notifications unavailable: the app sent no notification token. Log in again in the app after allowing the notifications.",
            comment: "Device without push token"
        )
        static let deleteDevice = NSLocalizedString("Delete device", comment: "Delete a device")
        static let deleteDeviceConfirm = NSLocalizedString(
            "Delete the device \"%@\"? It will no longer receive notifications.",
            comment: "Delete a device confirmation"
        )
        static let browsers = NSLocalizedString("Web browsers", comment: "Web browsers of the account")
        static let browsersHelp = NSLocalizedString(
            "Browsers from which you logged in to the portal. Removing one does not close its session: it shows up again at its next login.",
            comment: "Web browsers help"
        )
        static let noBrowser = NSLocalizedString("No browser recorded.", comment: "No web browser")
        static let firstLogin = NSLocalizedString("First login: %@", comment: "First login of a browser")
        static let deleteBrowser = NSLocalizedString("Remove the browser", comment: "Remove a browser")
        static let deleteBrowserConfirm = NSLocalizedString(
            "Remove the browser “%@” from the list? Its session is not closed.",
            comment: "Remove a browser confirmation"
        )
        static let delete = NSLocalizedString("Delete", comment: "Delete button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
    }

    // MARK: - Body

    var body: some View {
        content
            .navigationTitle(Strings.title)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
            .alert(Strings.deleteDevice, isPresented: isPresent($deviceToDelete), presenting: deviceToDelete) { device in
                Button(Strings.delete, role: .destructive) { Task { await viewModel.delete(device) } }
                Button(Strings.cancel, role: .cancel) {}
            } message: { device in
                Text(String(format: Strings.deleteDeviceConfirm, name(of: device)))
            }
            .alert(Strings.deleteBrowser, isPresented: isPresent($browserToDelete), presenting: browserToDelete) { browser in
                Button(Strings.delete, role: .destructive) { Task { await viewModel.delete(browser) } }
                Button(Strings.cancel, role: .cancel) {}
            } message: { browser in
                Text(String(format: Strings.deleteBrowserConfirm, browser.label ?? ""))
            }
    }

    // MARK: - View Components

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            ProgressView()
        } else if let error = viewModel.loadError {
            ContentUnavailableView(Strings.title, systemImage: "iphone.slash", description: Text(error))
        } else {
            List {
                devicesSection
                browsersSection
            }
            .listStyle(.insetGrouped)
            .refreshable { await viewModel.load() }
        }
    }

    private var devicesSection: some View {
        Section {
            if viewModel.devices.isEmpty {
                Text(Strings.noDevice).foregroundStyle(.secondary)
            }
            ForEach(viewModel.devices) { device in
                deviceRow(device)
            }
        } header: {
            Text(Strings.mobile)
        } footer: {
            ProfileResultText(message: viewModel.message, failed: viewModel.failed)
        }
    }

    @ViewBuilder
    private var browsersSection: some View {
        if let browsers = viewModel.browsers {
            Section {
                if browsers.isEmpty {
                    Text(Strings.noBrowser).foregroundStyle(.secondary)
                }
                ForEach(browsers) { browser in
                    browserRow(browser)
                }
            } header: {
                Text(Strings.browsers)
            } footer: {
                Text(Strings.browsersHelp)
            }
        }
    }

    private func deviceRow(_ device: MobileDevice) -> some View {
        let current = viewModel.isCurrent(device)
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: "iphone").foregroundStyle(.orange).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name(of: device)).font(Typography.body)
                if current { Text(Strings.current).font(Typography.footnote).foregroundStyle(.pink) }
                details([
                    device.system,
                    device.appVersion.map { String(format: Strings.appVersion, $0) },
                    ServerDate.display(device.lastLogin).map { String(format: Strings.lastUsed, $0) },
                ])
                if device.token == nil { Text(Strings.noPush).font(Typography.footnote).foregroundStyle(.orange) }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            if !current {
                deleteButton(Strings.deleteDevice) { deviceToDelete = device }
            }
        }
    }

    private func browserRow(_ browser: WebBrowser) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "globe").foregroundStyle(.orange).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(browser.label ?? Strings.unnamed).font(Typography.body).lineLimit(2)
                details([
                    ServerDate.display(browser.lastLogin).map { String(format: Strings.lastUsed, $0) },
                    ServerDate.display(browser.createdAt).map { String(format: Strings.firstLogin, $0) },
                ])
            }
            .accessibilityElement(children: .combine)
            Spacer()
            deleteButton(Strings.deleteBrowser) { browserToDelete = browser }
        }
    }

    private func details(_ lines: [String?]) -> some View {
        ForEach(lines.compactMap { $0 }, id: \.self) { line in
            Text(line).font(Typography.footnote).foregroundStyle(.secondary)
        }
    }

    private func deleteButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Image(systemName: "trash.fill")
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }

    private func name(of device: MobileDevice) -> String {
        device.name.flatMap { $0.isEmpty ? nil : $0 } ?? Strings.unnamed
    }

    private func isPresent<Item>(_ item: Binding<Item?>) -> Binding<Bool> {
        Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
}
