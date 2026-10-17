//
//  CategoryIcon.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import UIKit

/// SF Symbol shown for an icon name stored by the server.
///
/// The categories edited from the portal keep SF Symbols names, but the starter data of a
/// new server (and its insights) use Material Icons names (`shopping_cart`, `local_gas_station`):
/// those are mapped to the closest SF Symbol.
enum CategoryIcon {

    // MARK: - Constants

    static let fallback = "star"

    /// Material Icons name -> SF Symbol name.
    private static let materialToSymbol: [String: String] = [
        "restaurant": "fork.knife",
        "local_dining": "fork.knife",
        "lunch_dining": "takeoutbag.and.cup.and.straw",
        "shopping_cart": "cart.fill",
        "shopping_basket": "basket.fill",
        "shopping_bag": "bag.fill",
        "storefront": "storefront.fill",
        "bakery_dining": "birthday.cake.fill",
        "local_cafe": "cup.and.saucer.fill",
        "home": "house.fill",
        "house": "house.fill",
        "apartment": "building.2.fill",
        "bolt": "bolt.fill",
        "water_drop": "drop.fill",
        "wifi": "wifi",
        "local_fire_department": "flame.fill",
        "verified_user": "checkmark.shield.fill",
        "shield": "shield.fill",
        "directions_car": "car.fill",
        "local_gas_station": "fuelpump.fill",
        "train": "tram.fill",
        "tram": "tram.fill",
        "directions_bus": "bus.fill",
        "pedal_bike": "bicycle",
        "local_parking": "parkingsign.circle.fill",
        "flight": "airplane",
        "local_hospital": "cross.case.fill",
        "medical_services": "cross.case.fill",
        "medication": "pills.fill",
        "favorite": "heart.fill",
        "sports_esports": "gamecontroller.fill",
        "subscriptions": "play.rectangle.fill",
        "theater_comedy": "theatermasks.fill",
        "movie": "film.fill",
        "music_note": "music.note",
        "tv": "tv.fill",
        "child_care": "figure.and.child.holdinghands",
        "family_restroom": "figure.2.and.child.holdinghands",
        "account_balance": "building.columns.fill",
        "account_balance_wallet": "wallet.bifold.fill",
        "local_atm": "banknote.fill",
        "payments": "banknote.fill",
        "attach_money": "dollarsign.circle.fill",
        "euro": "eurosign.circle.fill",
        "credit_card": "creditcard.fill",
        "currency_exchange": "eurosign.arrow.circlepath",
        "swap_horiz": "arrow.left.arrow.right",
        "sync_alt": "arrow.left.arrow.right",
        "work": "briefcase.fill",
        "savings": "banknote.fill",
        "trending_up": "chart.line.uptrend.xyaxis",
        "trending_down": "chart.line.downtrend.xyaxis",
        "show_chart": "chart.xyaxis.line",
        "analytics": "chart.bar.fill",
        "pie_chart": "chart.pie.fill",
        "receipt_long": "list.bullet.rectangle.portrait.fill",
        "health_and_safety": "cross.case.circle.fill",
        "warning": "exclamationmark.triangle.fill",
        "checkroom": "tshirt.fill",
        "school": "graduationcap.fill",
        "menu_book": "book.fill",
        "pets": "pawprint.fill",
        "build": "wrench.fill",
        "handyman": "wrench.and.screwdriver.fill",
        "construction": "hammer.fill",
        "card_giftcard": "gift.fill",
        "celebration": "party.popper.fill",
        "park": "tree.fill",
        "eco": "leaf.fill",
        "phone": "phone.fill",
        "smartphone": "iphone",
        "computer": "desktopcomputer",
        "laptop": "laptopcomputer",
        "mail": "envelope.fill",
        "settings": "gearshape.fill",
        "star": "star.fill",
        "person": "person.fill",
        "group": "person.2.fill",
        "groups": "person.3.fill",
        "fitness_center": "dumbbell.fill",
        "content_cut": "scissors",
        "umbrella": "umbrella.fill",
        "percent": "percent",
        "help_center": "questionmark.square.fill",
        "category": "square.grid.2x2.fill"
    ]

    // MARK: - Public Methods

    /// SF Symbol for a stored icon: the name itself when it is an SF Symbol, its mapping
    /// when it is a Material Icons name, otherwise `fallback`.
    static func symbolName(for icon: String?) -> String {
        let name = icon?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !name.isEmpty else { return fallback }
        if let mapped = materialToSymbol[name] { return mapped }
        return UIImage(systemName: name) != nil ? name : fallback
    }
}
