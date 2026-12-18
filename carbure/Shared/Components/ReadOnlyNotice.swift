//
//  ReadOnlyNotice.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/12/2026.
//

import SwiftUI

/// Shown in place of the write actions to a read-only member (role viewer), who can read
/// the household data but not change it.
struct ReadOnlyNotice: View {

    private enum Strings {
        static var notice: String {
            NSLocalizedString("Read-only account: you can view, not change", comment: "Read-only member, in place of the actions")
        }
    }

    var body: some View {
        Label(Strings.notice, systemImage: "lock.fill")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .accessibilityElement(children: .combine)
    }
}

#Preview {
    ReadOnlyNotice()
}
