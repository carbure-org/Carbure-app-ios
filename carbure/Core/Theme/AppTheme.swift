//
//  AppTheme.swift
//  carbure
//
//  Created by Ludovic Toinel on October 2026.
//

import SwiftUI

/// Display theme of the user, shared with the web portal (`theme` of the user profile).
enum AppTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    /// Follows the light or dark appearance of the system.
    case system
    case light
    case dark

    var id: String { rawValue }

    /// Scheme forced on the interface; `nil` follows the system.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var title: String {
        switch self {
        case .system: NSLocalizedString("System", comment: "Theme following the system appearance")
        case .light: NSLocalizedString("Light", comment: "Light theme")
        case .dark: NSLocalizedString("Dark", comment: "Dark theme")
        }
    }

    var iconName: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }
}

/// The part of `GET user/me` the app uses: the theme, the role, and the fields of My profile.
struct UserProfile: Decodable, Sendable, Equatable {
    let id: Int
    /// `nil` when the server does not know the themes yet, or sends an unknown one.
    let theme: AppTheme?
    /// `admin`, `member` or `viewer` (read-only); `nil` on servers without roles (before 1.14.0).
    let role: String?
    var username: String?
    var firstname: String?
    var lastname: String?
    var email: String?
    /// Language of the portal, of the notifications and of the emails (`fr`, `en`…).
    var language: String?

    private enum CodingKeys: String, CodingKey {
        case id, theme, role, username, firstname, lastname, email, language
    }

    init(id: Int, theme: AppTheme?, role: String? = nil) {
        self.id = id
        self.theme = theme
        self.role = role
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = Int(container.decodeLenientString(forKey: .id)) ?? 0
        theme = (try? container.decodeIfPresent(String.self, forKey: .theme)).flatMap { $0.flatMap(AppTheme.init(rawValue:)) }
        role = container.decodeOptionalString(forKey: .role)
        username = container.decodeOptionalString(forKey: .username)
        firstname = container.decodeOptionalString(forKey: .firstname)
        lastname = container.decodeOptionalString(forKey: .lastname)
        email = container.decodeOptionalString(forKey: .email)
        language = container.decodeOptionalString(forKey: .language)
    }

    /// First and last names, else the username: the name shown in the menu.
    var displayName: String {
        let name = [firstname, lastname].compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return name.isEmpty ? username ?? "" : name
    }
}
