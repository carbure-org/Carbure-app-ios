//
//  Error+Cancellation.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

extension Error {
    /// Whether the error only says that the task was cancelled, e.g. a load superseded by
    /// a newer one: nothing to show to the user.
    var isCancellation: Bool {
        self is CancellationError || (self as? URLError)?.code == .cancelled
    }
}
