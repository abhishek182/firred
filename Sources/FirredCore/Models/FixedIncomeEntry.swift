import Foundation

/// Specific subtype for fixed income instruments.
public enum FixedIncomeType: String, Codable, Sendable, CaseIterable, Identifiable {
    case ppf = "Public Provident Fund (PPF)"
    case epf = "Employees' Provident Fund (EPF/VPF)"
    case npsTier1 = "National Pension System (NPS Tier 1)"
    case npsTier2 = "National Pension System (NPS Tier 2)"
    case sgb = "Sovereign Gold Bonds (SGB)"
    case fixedDeposit = "Fixed Deposit (FD)"
    case usTreasury = "US Treasury Bill / CD"

    public var id: String { rawValue }

    public var defaultJurisdiction: CountryJurisdiction {
        switch self {
        case .usTreasury:
            return .unitedStates
        default:
            return .india
        }
    }

    public var defaultCurrency: CurrencyCode {
        switch self {
        case .usTreasury:
            return .usd
        default:
            return .inr
        }
    }

    public var defaultCategory: InstrumentCategory {
        switch self {
        case .ppf: return .inPPF
        case .epf: return .inEPF
        case .npsTier1, .npsTier2: return .inNPS
        case .sgb: return .inSGB
        case .fixedDeposit: return .inFixedDeposit
        case .usTreasury: return .usTreasuryBill
        }
    }

    public var defaultLiquidityTier: LiquidityTier {
        switch self {
        case .ppf, .epf, .npsTier1:
            return .locked
        case .fixedDeposit:
            return .penaltyOrConditional
        case .npsTier2, .sgb:
            return .standardT3
        case .usTreasury:
            return .instant
        }
    }

    public var defaultInterestRatePercent: Double {
        switch self {
        case .ppf: return 7.10
        case .epf: return 8.25
        case .npsTier1, .npsTier2: return 9.50
        case .sgb: return 2.50
        case .fixedDeposit: return 7.00
        case .usTreasury: return 5.25
        }
    }
}

/// Represents an individual fixed income entry manually managed by the user.
public struct FixedIncomeEntry: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var type: FixedIncomeType
    public var name: String
    public var institution: String
    public var balanceOrPrincipal: Decimal
    public var interestRatePercent: Double
    public var maturityDate: Date?
    public var notes: String

    public init(
        id: UUID = UUID(),
        type: FixedIncomeType,
        name: String,
        institution: String,
        balanceOrPrincipal: Decimal,
        interestRatePercent: Double? = nil,
        maturityDate: Date? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.institution = institution
        self.balanceOrPrincipal = balanceOrPrincipal
        self.interestRatePercent = interestRatePercent ?? type.defaultInterestRatePercent
        self.maturityDate = maturityDate
        self.notes = notes
    }

    /// Converts this fixed income entry into a core `Account` and `Holding`.
    public func toAccount() -> Account {
        let holding = Holding(
            id: UUID(),
            symbolOrIdentifier: name,
            name: "\(type.rawValue) - \(name)",
            jurisdiction: type.defaultJurisdiction,
            nativeCurrency: type.defaultCurrency,
            category: type.defaultCategory,
            quantity: 1,
            averageCostBasisNative: balanceOrPrincipal,
            currentPriceNative: balanceOrPrincipal,
            lastPriceUpdate: Date()
        )

        return Account(
            id: id,
            name: name,
            institution: institution,
            jurisdiction: type.defaultJurisdiction,
            nativeCurrency: type.defaultCurrency,
            primaryCategory: type.defaultCategory,
            liquidityTier: type.defaultLiquidityTier,
            isLiquidForFIRE: type.defaultLiquidityTier.isImmediatelyRealizable,
            holdings: [holding]
        )
    }
}
