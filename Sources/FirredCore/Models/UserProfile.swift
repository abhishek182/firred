import Foundation

/// Core configuration and FIRE parameters for the early retiree.
public struct UserProfile: Codable, Sendable, Equatable {
    public var name: String
    public var currentAge: Int
    public var lifeExpectancyAge: Int
    public var homeCountry: CountryJurisdiction
    public var baseCurrency: CurrencyCode
    public var targetSWRPercent: Double
    public var upperGuardrailPercent: Double
    public var lowerGuardrailPercent: Double
    public var cashCushionTargetMonths: Int
    public var homeCountryInflationPercent: Double
    public var monthlyBaselineExpenseNative: Decimal
    public var activeJurisdictions: [CountryJurisdiction]
    public var hasCompletedOnboarding: Bool
    public var isGemmaAIEnabled: Bool
    public var gemmaModelVariant: String

    public init(
        name: String = "Abhishek",
        currentAge: Int = 37,
        lifeExpectancyAge: Int = 95,
        homeCountry: CountryJurisdiction = .india,
        baseCurrency: CurrencyCode = .inr,
        monthlyBaselineExpenseNative: Decimal = 150_000,
        activeJurisdictions: [CountryJurisdiction] = [.india, .unitedStates],
        hasCompletedOnboarding: Bool = false,
        targetSWRPercent: Double = 3.25,
        upperGuardrailPercent: Double = 3.90,
        lowerGuardrailPercent: Double = 2.60,
        cashCushionTargetMonths: Int = 36,
        homeCountryInflationPercent: Double = 6.0,
        isGemmaAIEnabled: Bool = true,
        gemmaModelVariant: String = "gemma-2-2b-it-4bit"
    ) {
        self.name = name
        self.currentAge = currentAge
        self.lifeExpectancyAge = lifeExpectancyAge
        self.homeCountry = homeCountry
        self.baseCurrency = baseCurrency
        self.monthlyBaselineExpenseNative = monthlyBaselineExpenseNative
        self.activeJurisdictions = activeJurisdictions
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.targetSWRPercent = targetSWRPercent
        self.upperGuardrailPercent = upperGuardrailPercent
        self.lowerGuardrailPercent = lowerGuardrailPercent
        self.cashCushionTargetMonths = cashCushionTargetMonths
        self.homeCountryInflationPercent = homeCountryInflationPercent
        self.isGemmaAIEnabled = isGemmaAIEnabled
        self.gemmaModelVariant = gemmaModelVariant
    }

    /// Time horizon in years from current age to life expectancy.
    public var horizonYears: Int {
        max(1, lifeExpectancyAge - currentAge)
    }
}
