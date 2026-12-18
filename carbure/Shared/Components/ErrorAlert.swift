//
//  ErrorAlert.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import SwiftUI

extension View {
    /// Present `error` in an alert while it is set, and clear it once dismissed.
    func errorAlert(_ error: Binding<Error?>) -> some View {
        alert(
            NSLocalizedString("Error", comment: "Title of an error alert"),
            isPresented: Binding(
                get: { error.wrappedValue != nil },
                set: { if !$0 { error.wrappedValue = nil } }
            ),
            presenting: error.wrappedValue
        ) { _ in
            Button(NSLocalizedString("OK", comment: "Dismisses an alert"), role: .cancel) {}
        } message: { error in
            Text(error.localizedDescription)
        }
    }
}
