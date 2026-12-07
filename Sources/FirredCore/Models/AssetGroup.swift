import Foundation

/// User-facing grouping of accounts on the Accounts screen.
/// Collapses the many jurisdiction-specific `InstrumentCategory` cases into a handful of plain categories.
public enum AssetGroup: String, Codable, Sendable, CaseIterable, Identifiable, Comparable {
    case cash
    case mutualFunds
    case stocksAndETFs
    case retirement
    case fixedIncome
    case realEstate
    case goldAndOthers

    public var id: String { rawValue }

    public init(category: InstrumentCategory) {
        switch category {
        case .cashSavings:
            self = .cash
        case .inMutualFundDirect:
            self = .mutualFunds
        case .usStockOrETF, .inDirectEquity, .ucitsETF:
            self = .stocksAndETFs
        case .us401k, .usTraditionalIRA, .usRothIRA, .inPPF, .inEPF, .inNPS:
            self = .retirement
        case .usTreasuryBill, .inFixedDeposit:
            self = .fixedIncome
        case .realEstate:
            self = .realEstate
        case .inSGB, .preciousMetals, .crypto, .other:
            self = .goldAndOthers
        }
    }

    public var displayName: String {
        switch self {
        case .cash: return "Cash & Savings"
        case .mutualFunds: return "Mutual Funds"
        case .stocksAndETFs: return "Stocks & ETFs"
        case .retirement: return "Retirement"
        case .fixedIncome: return "Fixed Income"
        case .realEstate: return "Real Estate"
        case .goldAndOthers: return "Gold & Others"
        }
    }

    /// Display order: most liquid first.
    public var sortOrder: Int {
        switch self {
        case .cash: return 0
        case .mutualFunds: return 1
        case .stocksAndETFs: return 2
        case .fixedIncome: return 3
        case .retirement: return 4
        case .goldAndOthers: return 5
        case .realEstate: return 6
        }
    }

    public static func < (lhs: AssetGroup, rhs: AssetGroup) -> Bool {
        lhs.sortOrder < rhs.sortOrder
    }
}

public extension Account {
    var assetGroup: AssetGroup { AssetGroup(category: primaryCategory) }
}

public extension LiquidityTier {
    /// Short plain-language availability label for chips ("Ready now", "1–3 days", …).
    var availabilityLabel: String {
        switch self {
        case .instant: return "Ready now"
        case .standardT3: return "1–3 days"
        case .penaltyOrConditional: return "Early access costs a penalty"
        case .locked: return "Locked"
        }
    }
}
