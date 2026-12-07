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

/// One Accounts-screen category: its accounts (largest first) and their total in the base currency.
public struct AssetGroupSummary: Sendable, Identifiable, Equatable {
    public let group: AssetGroup
    public let accounts: [Account]
    public let totalBase: Decimal

    public var id: AssetGroup { group }

    public init(group: AssetGroup, accounts: [Account], totalBase: Decimal) {
        self.group = group
        self.accounts = accounts
        self.totalBase = totalBase
    }

    /// Groups accounts by `AssetGroup`, most liquid group first, skipping empty groups.
    /// - Parameter valueInBase: an account's value converted to the base currency.
    public static func summarize(_ accounts: [Account], valueInBase: (Account) -> Decimal) -> [AssetGroupSummary] {
        let byGroup = Dictionary(grouping: accounts, by: \.assetGroup)
        return AssetGroup.allCases.sorted().compactMap { group in
            guard let members = byGroup[group], !members.isEmpty else { return nil }
            let valued = members.map { ($0, valueInBase($0)) }
            let sorted = valued.sorted { lhs, rhs in
                lhs.1 != rhs.1 ? lhs.1 > rhs.1 : lhs.0.name.localizedCaseInsensitiveCompare(rhs.0.name) == .orderedAscending
            }
            let total = valued.reduce(Decimal.zero) { $0 + $1.1 }
            return AssetGroupSummary(group: group, accounts: sorted.map(\.0), totalBase: total)
        }
    }
}
