import Foundation

/// Classification of physical real estate holdings for FIRE decumulation and tax awareness.
public enum RealEstatePropertyType: String, Codable, Sendable, CaseIterable, Identifiable {
    case primaryResidence = "Primary Residence"
    case rentalProperty = "Rental / Investment Property"
    case commercial = "Commercial Property"
    case landOrPlot = "Land / Plot"
    case vacationHome = "Vacation / Second Home"

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .primaryResidence: return "Primary Home"
        case .rentalProperty: return "Rental"
        case .commercial: return "Commercial"
        case .landOrPlot: return "Land / Plot"
        case .vacationHome: return "Second Home"
        }
    }

    public var icon: String {
        switch self {
        case .primaryResidence: return "house.fill"
        case .rentalProperty: return "building.2.fill"
        case .commercial: return "building.columns.fill"
        case .landOrPlot: return "map.fill"
        case .vacationHome: return "sun.horizon.fill"
        }
    }
}

/// Real-estate-specific metadata stored on an `Account` representing a property asset.
public struct RealEstateDetails: Codable, Sendable, Equatable {
    public var propertyType: RealEstatePropertyType
    public var location: String
    public var estimatedMarketValueNative: Decimal
    public var mortgageBalanceNative: Decimal
    public var purchasePriceNative: Decimal?
    public var annualRentalIncomeNative: Decimal?
    public var notes: String

    public init(
        propertyType: RealEstatePropertyType,
        location: String = "",
        estimatedMarketValueNative: Decimal,
        mortgageBalanceNative: Decimal = Decimal.zero,
        purchasePriceNative: Decimal? = nil,
        annualRentalIncomeNative: Decimal? = nil,
        notes: String = ""
    ) {
        self.propertyType = propertyType
        self.location = location
        self.estimatedMarketValueNative = estimatedMarketValueNative
        self.mortgageBalanceNative = mortgageBalanceNative
        self.purchasePriceNative = purchasePriceNative
        self.annualRentalIncomeNative = annualRentalIncomeNative
        self.notes = notes
    }

    /// Net equity in the property (`max(0, estimatedMarketValueNative - mortgageBalanceNative)`).
    public var netEquityNative: Decimal {
        max(Decimal.zero, estimatedMarketValueNative - mortgageBalanceNative)
    }

    /// Loan-to-value (LTV) ratio as a percentage (0–100+). Returns 0 if market value is zero.
    public var loanToValuePercent: Double {
        guard estimatedMarketValueNative > 0 else { return 0.0 }
        let ratio = (mortgageBalanceNative / estimatedMarketValueNative) * 100
        return NSDecimalNumber(decimal: ratio).doubleValue
    }

    /// Gross annual rental yield percentage relative to estimated market value.
    public var grossRentalYieldPercent: Double? {
        guard let rental = annualRentalIncomeNative, rental > 0, estimatedMarketValueNative > 0 else {
            return nil
        }
        let yield = (rental / estimatedMarketValueNative) * 100
        return NSDecimalNumber(decimal: yield).doubleValue
    }
}

/// Represents a physical real estate property manually tracked by the user.
public struct RealEstateAsset: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var propertyType: RealEstatePropertyType
    public var location: String
    public var jurisdiction: CountryJurisdiction
    public var nativeCurrency: CurrencyCode
    public var estimatedMarketValueNative: Decimal
    public var mortgageBalanceNative: Decimal
    public var purchasePriceNative: Decimal?
    public var annualRentalIncomeNative: Decimal?
    public var liquidityTier: LiquidityTier
    public var isLiquidForFIRE: Bool
    public var notes: String

    public init(
        id: UUID = UUID(),
        name: String,
        propertyType: RealEstatePropertyType = .primaryResidence,
        location: String = "",
        jurisdiction: CountryJurisdiction = .india,
        nativeCurrency: CurrencyCode = .inr,
        estimatedMarketValueNative: Decimal,
        mortgageBalanceNative: Decimal = Decimal.zero,
        purchasePriceNative: Decimal? = nil,
        annualRentalIncomeNative: Decimal? = nil,
        liquidityTier: LiquidityTier = .locked,
        isLiquidForFIRE: Bool = false,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.propertyType = propertyType
        self.location = location
        self.jurisdiction = jurisdiction
        self.nativeCurrency = nativeCurrency
        self.estimatedMarketValueNative = estimatedMarketValueNative
        self.mortgageBalanceNative = mortgageBalanceNative
        self.purchasePriceNative = purchasePriceNative
        self.annualRentalIncomeNative = annualRentalIncomeNative
        self.liquidityTier = liquidityTier
        self.isLiquidForFIRE = isLiquidForFIRE
        self.notes = notes
    }

    /// Net equity contributed to portfolio net worth in native currency.
    public var netEquityNative: Decimal {
        details.netEquityNative
    }

    /// Structured real estate metadata derived from this asset.
    public var details: RealEstateDetails {
        RealEstateDetails(
            propertyType: propertyType,
            location: location,
            estimatedMarketValueNative: estimatedMarketValueNative,
            mortgageBalanceNative: mortgageBalanceNative,
            purchasePriceNative: purchasePriceNative,
            annualRentalIncomeNative: annualRentalIncomeNative,
            notes: notes
        )
    }

    /// Converts this real estate property into a core `Account` backed by its net equity.
    public func toAccount() -> Account {
        let equity = netEquityNative
        let costBasis = purchasePriceNative ?? equity
        let holding = Holding(
            id: UUID(),
            symbolOrIdentifier: propertyType.shortLabel.uppercased(),
            name: "\(propertyType.rawValue) - \(name)",
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            category: .realEstate,
            quantity: 1,
            averageCostBasisNative: costBasis,
            currentPriceNative: equity,
            lastPriceUpdate: Date()
        )

        return Account(
            id: id,
            name: name,
            institution: location.isEmpty ? propertyType.rawValue : location,
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            primaryCategory: .realEstate,
            liquidityTier: liquidityTier,
            isLiquidForFIRE: isLiquidForFIRE,
            holdings: [holding],
            manualBalanceNative: equity,
            realEstateDetails: details
        )
    }
}
