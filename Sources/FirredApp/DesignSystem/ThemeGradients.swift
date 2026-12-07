import SwiftUI
import AppKit

public enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    public var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

public enum ThemeTokens {
    public static let obsidianDark = Color(hex: "0a0b0e")
    public static let charcoalSurface = Color(hex: "14161d")
    public static let elevatedSurface = Color(hex: "1d1f28")
    public static let cardHighlight = Color(hex: "252834")

    public static let lightBackground = Color(hex: "e2e8f0")
    public static let lightCard = Color(hex: "ffffff")
    public static let lightSurface = Color(hex: "f8fafc")
    public static let lightBorder = Color(hex: "cbd5e1")

    // Accent Colors
    public static let emeraldAccent = Color(hex: "10b981")
    public static let indigoAccent = Color(hex: "6366f1")
    public static let amberAccent = Color(hex: "f59e0b")
    public static let roseAccent = Color(hex: "f43f5e")
    public static let cyanAccent = Color(hex: "06b6d4")
}
