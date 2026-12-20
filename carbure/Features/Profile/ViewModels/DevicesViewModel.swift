//
//  DevicesViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// My devices: the mobile apps and the web browsers signed in with the account.
@MainActor
final class DevicesViewModel: ObservableObject {

    @Published private(set) var devices: [MobileDevice] = []
    /// `nil` on a server without the list of the browsers.
    @Published private(set) var browsers: [WebBrowser]?
    @Published private(set) var isLoading = true
    @Published private(set) var loadError: String?
    /// Result of the last removal.
    @Published private(set) var message: String?
    @Published private(set) var failed = false

    private let networkService: CarbureNetworkService
    /// Push token of this app, `nil` without one.
    private let currentToken: String?
    /// Name this app gives the server at login.
    private let currentName: String

    static let platform = "ios"

    private enum Strings {
        static let deviceDeleted = NSLocalizedString("Device deleted", comment: "Device removed from the account")
        static let browserDeleted = NSLocalizedString("Browser removed", comment: "Browser removed from the account")
    }

    init(networkService: CarbureNetworkService = .shared, currentToken: String? = nil, currentName: String? = nil) {
        self.networkService = networkService
        self.currentToken = currentToken ?? DeviceService.shared.deviceToken
        self.currentName = currentName ?? DeviceService.shared.deviceModelIdentifier
    }

    /// This device, which is not removed from here: by its token, or by its name without one.
    func isCurrent(_ device: MobileDevice) -> Bool {
        if let currentToken, !currentToken.isEmpty { return device.token == currentToken }
        return device.token == nil && device.name == currentName && device.platform == Self.platform
    }

    func load() async {
        isLoading = devices.isEmpty
        loadError = nil
        let network = networkService
        async let listed = Self.browsers(network)
        do {
            devices = try await network.fetchDevices()
            switch await listed {
            case .success(let found): browsers = found
            case .failure(let error): browsers = ProfileErrors.isMissingRoute(error) ? nil : browsers ?? []
            }
        } catch {
            _ = await listed
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    /// Remove `device`: it no longer receives the notifications.
    func delete(_ device: MobileDevice) async {
        await remove(done: Strings.deviceDeleted) {
            try await networkService.deleteDevice(id: device.id)
            devices.removeAll { $0.id == device.id }
        }
    }

    /// Forget `browser`, listed again at its next login.
    func delete(_ browser: WebBrowser) async {
        await remove(done: Strings.browserDeleted) {
            try await networkService.deleteBrowser(id: browser.id)
            browsers?.removeAll { $0.id == browser.id }
        }
    }

    private func remove(done: String, _ body: () async throws -> Void) async {
        message = nil
        do {
            try await body()
            message = done
            failed = false
        } catch {
            message = ProfileErrors.message(error)
            failed = true
        }
    }

    private nonisolated static func browsers(_ network: CarbureNetworkService) async -> Result<[WebBrowser], Error> {
        do {
            return .success(try await network.fetchBrowsers())
        } catch {
            return .failure(error)
        }
    }
}
