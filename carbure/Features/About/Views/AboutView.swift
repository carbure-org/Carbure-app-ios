//
//  AboutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI


// MARK: - About View

struct AboutView: View {
    
    private enum Strings {
        static let title = "À propos de Carbure"
        static let description = "Application de gestion financière personnelle"
        static let version = "Version 1.1"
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
