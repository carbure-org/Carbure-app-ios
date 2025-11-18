//
//  AboutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI


// MARK: - About View

/// Écran "À propos" affichant les informations d'application.
///
/// Responsibilities:
/// - Montrer le nom, la description et la version de l'application.
/// - Servir de destination statique depuis le menu.
struct AboutView: View {
    private enum Strings {
        static let title = NSLocalizedString("About Carbure", comment: "About screen title")
        static let description = NSLocalizedString("Personal finance management app", comment: "About description")
        static let version = NSLocalizedString("Version 1.1", comment: "App version")
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text(Strings.title)
                .font(.title)
            
            Text(Strings.description)
                .font(.body)
                .foregroundColor(.secondary)
            
            Text(Strings.version)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
