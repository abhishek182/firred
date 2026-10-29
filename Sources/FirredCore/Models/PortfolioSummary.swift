import Foundation

/// Represents a summarized allocation slice for reporting and charts.
public struct AssetAllocationSlice: Sendable, Identifiable, Equatable {
    public var id: String { name }
    public var name: String
    public var category: InstrumentCategory
    public var jurisdiction: CountryJurisdiction
    public var amountBase: Decimal
    public var percentage: Double
    public var colorHex: String

    public init(
        name: String,
        category: InstrumentCategory,
        jurisdiction: CountryJurisdiction,
        amountBase: Decimal,
        percentage: Double,
        colorHex: String
    ) {
        self.name = name
        self.category = category
        self.jurisdiction = jurisdiction
        self.amountBase = amountBase
        self.percentage = percentage
        self.colorHex = colorHex
    }
}

/// Represents the high-level decumulation vitals of a portfolio.
public struct PortfolioVitals: Sendable, Equatable {
    public var totalNetWorthBase: Decimal
    public var liquidNetWorthBase: Decimal
    public var lockedNetWorthBase: Decimal
    public var liquidRatioPercent: Double
    public var currentWithdrawalRatePercent: Double
    public var safeSpendingLimitBase: Decimal
    public var bucket1CashBase: Decimal
    public var runwayMonths: Double
    public var ytdBurnBase: Decimal
    public var remainingSafeCushionBase: Decimal
    public var guardrailStatus: GuardrailStatus

    public init(
        totalNetWorthBase: Decimal,
        liquidNetWorthBase: Decimal,
        lockedNetWorthBase: Decimal,
        liquidRatioPercent: Double,
        currentWithdrawalRatePercent: Double,
        safeSpendingLimitBase: Decimal,
        bucket1CashBase: Decimal,
        runwayMonths: Double,
        ytdBurnBase: Decimal,
        remainingSafeCushionBase: Decimal,
        guardrailStatus: GuardrailStatus
    ) {
        self.totalNetWorthBase = totalNetWorthBase
        self.liquidNetWorthBase = liquidNetWorthBase
        self.lockedNetWorthBase = lockedNetWorthBase
        self.liquidRatioPercent = liquidRatioPercent
        self.currentWithdrawalRatePercent = currentWithdrawalRatePercent
        self.safeSpendingLimitBase = safeSpendingLimitBase
        self.bucket1CashBase = bucket1CashBase
        self.runwayMonths = runwayMonths
        self.ytdBurnBase = ytdBurnBase
        self.remainingSafeCushionBase = remainingSafeCushionBase
        self.guardrailStatus = guardrailStatus
    }
}
