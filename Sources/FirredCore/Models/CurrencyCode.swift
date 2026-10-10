import Foundation

/// Supported currency codes for multi-currency conversion and valuation.
public enum CurrencyCode: String, Codable, Sendable, CaseIterable, Identifiable {
    case inr = "INR"
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case sgd = "SGD"

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .inr: return "₹"
        case .usd: return "$"
        case .eur: return "€"
        case .gbp: return "£"
        case .sgd: return "S$"
        }
    }

    public var name: String {
        switch self {
        case .inr: return "Indian Rupee"
        case .usd: return "US Dollar"
        case .eur: return "Euro"
        case .gbp: return "British Pound"
        case .sgd: return "Singapore Dollar"
        }
    }
}
