//
//  LogoutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI

struct LogoutView: View {
    
    // MARK: - Properties
    
    @AppStorage("isLoggedIn") private var isLoggedIn = true
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Constants
    
    private enum Strings {
        static let title = NSLocalizedString("Logout", comment: "Logout screen title")
        static let message = NSLocalizedString("Are you sure you want to logout?", comment: "Logout confirmation message")
        static let confirm = NSLocalizedString("Log out", comment: "Confirm logout button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: 20) {
            Text(Strings.message)
                .font(.body)
                .multilineTextAlignment(.center)
                .padding()
            
            HStack(spacing: 16) {
                Button(Strings.cancel) {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button(Strings.confirm) {
                    logout()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
            .padding()
        }
        .padding()
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Actions
    
    private func logout() {
        // Effacer les données de session
        isLoggedIn = false
        UserDefaults.standard.removeObject(forKey: "userToken")
        
        // La navigation vers LoginView sera gérée par CarbureApp
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        LogoutView()
    }
}
