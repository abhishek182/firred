import Foundation
import FirredCore

/// Ephemeral data structure holding user input during the 3-step onboarding wizard.
public struct OnboardingDraft: Sendable, Equatable {
    public var name: String
    public var currentAge: Int
    public var homeCountry: CountryJurisdiction
    public var baseCurrency: CurrencyCode
    public var activeCurrencies: Set<CurrencyCode>
    public var annualExpenses: Decimal
    public var yearsAssetsMustLast: Int
    public var targetSWRPercent: Double
    public var cashCushionTargetMonths: Int
    public var isAdvancedOpen: Bool

    public init(
        name: String = "",
        currentAge: Int = 37,
        homeCountry: CountryJurisdiction = .india,
        baseCurrency: CurrencyCode = .inr,
        activeCurrencies: Set<CurrencyCode> = [.inr],
        annualExpenses: Decimal = 1_800_000,
        yearsAssetsMustLast: Int = 50,
        targetSWRPercent: Double = 3.5,
        cashCushionTargetMonths: Int = 24,
        isAdvancedOpen: Bool = false
    ) {
        self.name = name
        self.currentAge = currentAge
        self.homeCountry = homeCountry
        self.baseCurrency = baseCurrency
        self.activeCurrencies = activeCurrencies
        self.annualExpenses = annualExpenses
        self.yearsAssetsMustLast = yearsAssetsMustLast
        self.targetSWRPercent = targetSWRPercent
        self.cashCushionTargetMonths = cashCushionTargetMonths
        self.isAdvancedOpen = isAdvancedOpen
    }

    /// Calculated monthly baseline expenses (annual ÷ 12).
    public var monthlyExpenses: Decimal {
        annualExpenses > 0 ? (annualExpenses / 12) : Decimal.zero
    }

    /// Target life expectancy age (age + years assets must last).
    public var lifeExpectancyAge: Int {
        currentAge + yearsAssetsMustLast
    }

    /// Validation check for Step 1.
    public var isStep1Valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        currentAge >= 18 && currentAge <= 80 &&
        !activeCurrencies.isEmpty
    }

    /// Validation check for Step 2.
    public var isStep2Valid: Bool {
        annualExpenses > 0 &&
        yearsAssetsMustLast >= 10 && yearsAssetsMustLast <= 70 &&
        targetSWRPercent > 0 && targetSWRPercent <= 10 &&
        cashCushionTargetMonths >= 6 && cashCushionTargetMonths <= 120
    }

    /// Converts this draft to a finalized core `UserProfile`.
    public func toUserProfile() -> UserProfile {
        let jurisdictions = activeCurrencies.map { currency -> CountryJurisdiction in
            switch currency {
            case .inr: return .india
            case .usd: return .unitedStates
            case .eur: return .europeanUnion
            case .gbp: return .unitedKingdom
            case .sgd: return .singapore
            }
        }

        var uniqueJurisdictions = Array(Set(jurisdictions))
        if !uniqueJurisdictions.contains(homeCountry) {
            uniqueJurisdictions.append(homeCountry)
        }

        let trimmedName = name.trimmingCharacters(in: .whitespaces)

        return UserProfile(
            name: trimmedName.isEmpty ? "Investor" : trimmedName,
            currentAge: currentAge,
            lifeExpectancyAge: lifeExpectancyAge,
            homeCountry: homeCountry,
            baseCurrency: baseCurrency,
            monthlyBaselineExpenseNative: monthlyExpenses,
            activeJurisdictions: uniqueJurisdictions,
            hasCompletedOnboarding: true,
            targetSWRPercent: targetSWRPercent,
            upperGuardrailPercent: targetSWRPercent * 1.20,
            lowerGuardrailPercent: targetSWRPercent * 0.80,
            cashCushionTargetMonths: cashCushionTargetMonths,
            homeCountryInflationPercent: homeCountry == .india ? 6.0 : 2.5,
            isGemmaAIEnabled: true
        )
    }

    /// Syncs base currency and default chip when home country changes.
    public mutating func updateHomeCountry(_ newCountry: CountryJurisdiction) {
        homeCountry = newCountry
        switch newCountry {
        case .india:
            baseCurrency = .inr
            activeCurrencies.insert(.inr)
            if annualExpenses == 60_000 { annualExpenses = 1_800_000 }
        case .unitedStates, .global:
            baseCurrency = .usd
            activeCurrencies.insert(.usd)
            if annualExpenses == 1_800_000 { annualExpenses = 60_000 }
        case .unitedKingdom:
            baseCurrency = .gbp
            activeCurrencies.insert(.gbp)
            if annualExpenses == 1_800_000 { annualExpenses = 50_000 }
        case .europeanUnion:
            baseCurrency = .eur
            activeCurrencies.insert(.eur)
            if annualExpenses == 1_800_000 { annualExpenses = 55_000 }
        case .singapore:
            baseCurrency = .sgd
            activeCurrencies.insert(.sgd)
            if annualExpenses == 1_800_000 { annualExpenses = 80_000 }
        }
    }
}
