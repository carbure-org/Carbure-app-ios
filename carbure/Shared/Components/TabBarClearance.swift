//
//  TabBarClearance.swift
//  carbure
//
//  Created by Ludovic Toinel on December 2026.
//

import SwiftUI

extension EnvironmentValues {
    /// Height covered by `MainView`'s floating tab bar at the bottom of the tab content.
    ///
    /// Content runs under the bar so its background reaches the screen edge; views that
    /// do not scroll add this to their bottom margin to stay clear of it. A safe area
    /// inset cannot do it: split view columns do not inherit it.
    @Entry var tabBarClearance: CGFloat = 0
}
