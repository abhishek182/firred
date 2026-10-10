import Foundation

/// Represents the sovereign jurisdiction regulating an investment instrument or tax wrapper.
public enum CountryJurisdiction: String, Codable, Sendable, CaseIterable, Identifiable {
    case unitedStates = "US"
    case india = "IN"
    case unitedKingdom = "UK"
    case europeanUnion = "EU"
    case singapore = "SG"
    case global = "GLOBAL"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .unitedStates: return "United States"
        case .india: return "India"
        case .unitedKingdom: return "United Kingdom"
        case .europeanUnion: return "European Union"
        case .singapore: return "Singapore"
        case .global: return "Global / Offshore"
        }
    }

    public var flagEmoji: String {
        switch self {
        case .unitedStates: return "🇺🇸"
        case .india: return "🇮🇳"
        case .unitedKingdom: return "🇬🇧"
        case .europeanUnion: return "🇪🇺"
        case .singapore: return "🇸🇬"
        case .global: return "🌐"
        }
    }
}
