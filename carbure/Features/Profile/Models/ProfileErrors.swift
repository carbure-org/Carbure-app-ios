//
//  ProfileErrors.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Messages of the refusals of the account routes, in the language of the app.
enum ProfileErrors {

    /// Whether the route is missing on an older server (404): its section is hidden.
    static func isMissingRoute(_ error: Error) -> Bool {
        (error as? ServerError)?.statusCode == ServerError.Status.notFound
    }

    /// The stable code of the error (`error_code`) in the language of the app when the app
    /// knows it, otherwise the message of the error.
    static func message(_ error: Error) -> String {
        guard let serverError = error as? ServerError, let code = serverError.code,
              let text = messages[code] else {
            return error.localizedDescription
        }
        switch code {
        case "password_too_short":
            return String(format: text, serverError.params["min"] ?? AccountDraft.minimumPassword)
        case "budget_alert_threshold_invalid":
            let range = NotificationSettings.budgetThresholds
            return String(format: text, serverError.params["min"] ?? range.lowerBound, serverError.params["max"] ?? range.upperBound)
        default:
            return text
        }
    }

    /// Messages of the stable error codes of the API the screens of the account meet.
    private static let messages: [String: String] = [
        "current_password_invalid": NSLocalizedString("The current password is wrong", comment: "API error current_password_invalid"),
        "current_password_required": NSLocalizedString(
            "The current password is required to change the password or the email",
            comment: "API error current_password_required"
        ),
        "email_exists": NSLocalizedString("This email is already used", comment: "API error email_exists"),
        "password_too_short": NSLocalizedString("The password must contain at least %d characters", comment: "API error password_too_short"),
        "mfa_code_invalid": NSLocalizedString("Invalid code. Please try again", comment: "API error mfa_code_invalid"),
        "mfa_already_enabled": NSLocalizedString(
            "Two-factor authentication is already enabled: disable it first",
            comment: "API error mfa_already_enabled"
        ),
        "mfa_not_enabled": NSLocalizedString("Two-factor authentication is not enabled", comment: "API error mfa_not_enabled"),
        "mfa_setup_missing": NSLocalizedString(
            "No registration of an authenticator app in progress",
            comment: "API error mfa_setup_missing"
        ),
        "alert_threshold_invalid": NSLocalizedString(
            "The alert threshold must be a positive amount",
            comment: "API error alert_threshold_invalid"
        ),
        "budget_alert_threshold_invalid": NSLocalizedString(
            "The budget alert threshold must be a whole number from %1$d to %2$d (percent)",
            comment: "API error budget_alert_threshold_invalid"
        ),
        "device_not_found": NSLocalizedString("Device not found", comment: "API error device_not_found"),
        "browser_not_found": NSLocalizedString("Trusted browser not found", comment: "API error browser_not_found"),
    ]
}
