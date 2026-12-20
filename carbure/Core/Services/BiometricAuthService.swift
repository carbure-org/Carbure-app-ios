//
//  BiometricAuthService.swift
//  carbure
//
//  Created by Ludovic Toinel on February 2026.
//

import Foundation
import LocalAuthentication

/// Service for handling biometric authentication (Face ID / Touch ID).
final class BiometricAuthService: BiometricAuthenticating, @unchecked Sendable {

    // MARK: - Types

    enum BiometricType {
        case none
        case touchID
        case faceID

        var displayName: String {
            switch self {
            case .none: return ""
            case .touchID: return "Touch ID"
            case .faceID: return "Face ID"
            }
        }

        var iconName: String {
            switch self {
            case .none: return ""
            case .touchID: return "touchid"
            case .faceID: return "faceid"
            }
        }
    }

    enum BiometricError: Error, LocalizedError {
        case notAvailable
        case notEnrolled
        case authenticationFailed
        case userCancelled
        case unknown(Error)

        var errorDescription: String? {
            switch self {
            case .notAvailable:
                return NSLocalizedString("Biometric authentication is not available on this device", comment: "Biometric not available error")
            case .notEnrolled:
                return NSLocalizedString("No biometric data is enrolled. Please set up Face ID or Touch ID in Settings", comment: "Biometric not enrolled error")
            case .authenticationFailed:
                return NSLocalizedString("Biometric authentication failed", comment: "Biometric auth failed error")
            case .userCancelled:
                return NSLocalizedString("Authentication was cancelled", comment: "Auth cancelled error")
            case .unknown(let error):
                return error.localizedDescription
            }
        }
    }

    // MARK: - Singleton

    static let shared = BiometricAuthService()

    // MARK: - Properties

    private let context = LAContext()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Properties

    /// The type of biometric authentication available on the device.
    var biometricType: BiometricType {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }

        switch context.biometryType {
        case .touchID:
            return .touchID
        case .faceID:
            return .faceID
        case .opticID:
            return .faceID // Treat opticID same as faceID for Vision Pro
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    /// Check if biometric authentication is available.
    var isBiometricAvailable: Bool {
        biometricType != .none
    }

    // MARK: - Public Methods

    /// Authenticate using biometrics.
    ///
    /// - Parameter reason: The reason displayed to the user.
    /// - Returns: True if authentication succeeded.
    func authenticate(reason: String) async throws -> Bool {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            if let laError = error as? LAError {
                throw mapLAError(laError)
            }
            throw BiometricError.notAvailable
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            return success
        } catch let laError as LAError {
            throw mapLAError(laError)
        } catch {
            throw BiometricError.unknown(error)
        }
    }

    // MARK: - Private Methods

    private func mapLAError(_ error: LAError) -> BiometricError {
        switch error.code {
        case .biometryNotAvailable:
            return .notAvailable
        case .biometryNotEnrolled:
            return .notEnrolled
        case .authenticationFailed:
            return .authenticationFailed
        case .userCancel, .userFallback, .systemCancel, .appCancel:
            return .userCancelled
        default:
            return .unknown(error)
        }
    }
}

// MARK: - Biometric Authenticating

/// Biometric authentication of the device, replaced by a fake one in the tests.
protocol BiometricAuthenticating: Sendable {
    var biometricType: BiometricAuthService.BiometricType { get }
    var isBiometricAvailable: Bool { get }
    func authenticate(reason: String) async throws -> Bool
}
