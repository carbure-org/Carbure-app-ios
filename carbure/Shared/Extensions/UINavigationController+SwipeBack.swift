//
//  UINavigationController+SwipeBack.swift
//  carbure
//
//  Created by Ludovic Toinel on December 2026.
//

import UIKit

/// Keeps the swipe from the screen's left edge going back to the previous screen when a
/// view hides the system back button for its own (`navigationBarBackButtonHidden`, e.g.
/// `BudgetDetailView`): hiding the button also turns the gesture off.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {

    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    /// Only when there is a screen to go back to: at the root the gesture would freeze
    /// the navigation.
    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
