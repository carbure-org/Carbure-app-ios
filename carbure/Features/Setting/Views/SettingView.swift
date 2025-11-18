//
//  SettingView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct SettingView: View {
    
    // MARK: - Properties
    
    @AppStorage("serverURL") private var serverURL: String = "http://192.168.2.2:3002/"
    @State private var isEditingURL = false
    @State private var showSaveConfirmation = false
    
    // MARK: - Constants
    
    private enum Layout {
        static let standardPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 24
        static let cornerRadius: CGFloat = 12
        static let iconSize: CGFloat = 24
    }
    
    private enum Typography {
        static let title = Font.title.bold()
        static let sectionTitle = Font.headline
        static let body = Font.body
        static let caption = Font.caption
    }
    
    private enum Strings {
        static let title = NSLocalizedString("Settings", comment: "Settings screen title")
        static let serverSection = NSLocalizedString("Server", comment: "Server section title")
        static let serverURL = NSLocalizedString("Server URL", comment: "Server URL label")
        static let serverURLPlaceholder = NSLocalizedString("http://example.com:3002/", comment: "Server URL placeholder")
        static let serverDescription = NSLocalizedString("The URL of your Carbure server", comment: "Server description")
        static let save = NSLocalizedString("Save", comment: "Save button title")
        static let saved = NSLocalizedString("Saved!", comment: "Saved confirmation text")
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                serverSection
            }
        }
        .overlay(alignment: .bottom) {
            if showSaveConfirmation {
                savedConfirmationView
            }
        }
        .padding()
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - View Components
    
    private var serverSection: some View {
        Section {
            serverURLField
            serverDescriptionView
        } header: {
            Text(Strings.serverSection)
                .font(Typography.sectionTitle)
        }
    }
    
    private var serverURLField: some View {
        HStack {
            Image(systemName: "server.rack")
                .font(.system(size: Layout.iconSize))
                .foregroundColor(.blue)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(Strings.serverURL)
                    .font(Typography.body)
                
                TextField(Strings.serverURLPlaceholder, text: $serverURL)
                    .textFieldStyle(.plain)
                    .autocapitalization(.none)
                    .keyboardType(.URL)
                    .onChange(of: serverURL) { _, _ in
                        isEditingURL = true
                    }
                    .accessibilityLabel(Strings.serverURL)
                    .accessibilityHint(Strings.serverDescription)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var serverDescriptionView: some View {
        Text(Strings.serverDescription)
            .font(Typography.caption)
            .foregroundColor(.secondary)
    }
    
    private var savedConfirmationView: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text(Strings.saved)
                .font(Typography.body)
                .foregroundColor(.primary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .fill(Color(.systemBackground))
                .shadow(radius: 8)
        )
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation {
                    showSaveConfirmation = false
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func saveSettings() {
        withAnimation {
            showSaveConfirmation = true
            isEditingURL = false
        }
    }
}

// MARK: - Preview

#Preview {
    SettingView()
}
