//
//  Theme.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import UIKit

// вынес все цвета из фигмы сюда чтобы не дублировать по экранам
enum Theme {
    static let background = UIColor(hex: 0x0B0F17)
    static let card = UIColor(hex: 0x151B26)
    static let cardLight = UIColor(hex: 0x1C2433)
    static let border = UIColor(hex: 0x242D3D)
    static let accent = UIColor(hex: 0x3B82F6)
    static let green = UIColor(hex: 0x34D399)
    static let textPrimary = UIColor.white
    static let textSecondary = UIColor(hex: 0x8B949E)

    // крашу навбар и таббар в темную тему сразу на все приложение
    static func applyGlobalAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = background
        navAppearance.shadowColor = .clear
        navAppearance.titleTextAttributes = [.foregroundColor: textPrimary]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: textPrimary]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().tintColor = accent

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = background
        tabAppearance.shadowColor = border

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().tintColor = accent
        UITabBar.appearance().unselectedItemTintColor = textSecondary
    }

    // накидываю темный фон, скругление и тонкую обводку на любую карточку из сториборда
    static func styleCard(_ view: UIView, radius: CGFloat = 14) {
        view.backgroundColor = card
        view.layer.cornerRadius = radius
        view.layer.borderWidth = 1
        view.layer.borderColor = border.cgColor
    }
}

// удобный инит чтобы задавать цвета обычным hex кодом
extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255
        let b = CGFloat(hex & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
