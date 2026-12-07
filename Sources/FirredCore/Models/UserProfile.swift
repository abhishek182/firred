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
    public var isCapitalPreservationEnabled: Bool
    public var capitalPreservationCutPercent: Double
    public var isProsperityRuleEnabled: Bool
    public var prosperityRaisePercent: Double
    public var isInflationSkipEnabled: Bool
    public var isPriorYearReturnNegative: Bool
    public var cashCushionTargetMonths: Int
    public var homeCountryInflationPercent: Double
    public var monthlyBaselineExpenseNative: Decimal
    public var activeJurisdictions: [CountryJurisdiction]
    public var hasCompletedOnboarding: Bool
    public var isGemmaAIEnabled: Bool
    public var gemmaModelVariant: String
    public var monthlyCheckInDay: Int
    public var isMonthlyReminderEnabled: Bool
    public var lastMonthlyCheckInDate: Date?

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
        isCapitalPreservationEnabled: Bool = true,
        capitalPreservationCutPercent: Double = 10.0,
        isProsperityRuleEnabled: Bool = true,
        prosperityRaisePercent: Double = 10.0,
        isInflationSkipEnabled: Bool = true,
        isPriorYearReturnNegative: Bool = false,
        cashCushionTargetMonths: Int = 36,
        homeCountryInflationPercent: Double = 6.0,
        isGemmaAIEnabled: Bool = true,
        gemmaModelVariant: String = "gemma-2-2b-it-4bit",
        monthlyCheckInDay: Int = 1,
        isMonthlyReminderEnabled: Bool = true,
        lastMonthlyCheckInDate: Date? = nil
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
        self.isCapitalPreservationEnabled = isCapitalPreservationEnabled
        self.capitalPreservationCutPercent = capitalPreservationCutPercent
        self.isProsperityRuleEnabled = isProsperityRuleEnabled
        self.prosperityRaisePercent = prosperityRaisePercent
        self.isInflationSkipEnabled = isInflationSkipEnabled
        self.isPriorYearReturnNegative = isPriorYearReturnNegative
        self.cashCushionTargetMonths = cashCushionTargetMonths
        self.homeCountryInflationPercent = homeCountryInflationPercent
        self.isGemmaAIEnabled = isGemmaAIEnabled
        self.gemmaModelVariant = gemmaModelVariant
        self.monthlyCheckInDay = monthlyCheckInDay
        self.isMonthlyReminderEnabled = isMonthlyReminderEnabled
        self.lastMonthlyCheckInDate = lastMonthlyCheckInDate
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Abhishek"
        self.currentAge = try container.decodeIfPresent(Int.self, forKey: .currentAge) ?? 37
        self.lifeExpectancyAge = try container.decodeIfPresent(Int.self, forKey: .lifeExpectancyAge) ?? 95
        self.homeCountry = try container.decodeIfPresent(CountryJurisdiction.self, forKey: .homeCountry) ?? .india
        self.baseCurrency = try container.decodeIfPresent(CurrencyCode.self, forKey: .baseCurrency) ?? .inr
        self.monthlyBaselineExpenseNative = try container.decodeIfPresent(Decimal.self, forKey: .monthlyBaselineExpenseNative) ?? 150_000
        self.activeJurisdictions = try container.decodeIfPresent([CountryJurisdiction].self, forKey: .activeJurisdictions) ?? [.india, .unitedStates]
        self.hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.targetSWRPercent = try container.decodeIfPresent(Double.self, forKey: .targetSWRPercent) ?? 3.25
        self.upperGuardrailPercent = try container.decodeIfPresent(Double.self, forKey: .upperGuardrailPercent) ?? 3.90
        self.lowerGuardrailPercent = try container.decodeIfPresent(Double.self, forKey: .lowerGuardrailPercent) ?? 2.60
        self.isCapitalPreservationEnabled = try container.decodeIfPresent(Bool.self, forKey: .isCapitalPreservationEnabled) ?? true
        self.capitalPreservationCutPercent = try container.decodeIfPresent(Double.self, forKey: .capitalPreservationCutPercent) ?? 10.0
        self.isProsperityRuleEnabled = try container.decodeIfPresent(Bool.self, forKey: .isProsperityRuleEnabled) ?? true
        self.prosperityRaisePercent = try container.decodeIfPresent(Double.self, forKey: .prosperityRaisePercent) ?? 10.0
        self.isInflationSkipEnabled = try container.decodeIfPresent(Bool.self, forKey: .isInflationSkipEnabled) ?? true
        self.isPriorYearReturnNegative = try container.decodeIfPresent(Bool.self, forKey: .isPriorYearReturnNegative) ?? false
        self.cashCushionTargetMonths = try container.decodeIfPresent(Int.self, forKey: .cashCushionTargetMonths) ?? 36
        self.homeCountryInflationPercent = try container.decodeIfPresent(Double.self, forKey: .homeCountryInflationPercent) ?? 6.0
        self.isGemmaAIEnabled = try container.decodeIfPresent(Bool.self, forKey: .isGemmaAIEnabled) ?? true
        self.gemmaModelVariant = try container.decodeIfPresent(String.self, forKey: .gemmaModelVariant) ?? "gemma-2-2b-it-4bit"
        self.monthlyCheckInDay = try container.decodeIfPresent(Int.self, forKey: .monthlyCheckInDay) ?? 1
        self.isMonthlyReminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .isMonthlyReminderEnabled) ?? true
        self.lastMonthlyCheckInDate = try container.decodeIfPresent(Date.self, forKey: .lastMonthlyCheckInDate)
    }

    /// Time horizon in years from current age to life expectancy.
    public var horizonYears: Int {
        max(1, lifeExpectancyAge - currentAge)
    }
}
