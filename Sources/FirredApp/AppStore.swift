import SwiftUI
import Observation
import FirredCore

@Observable
@MainActor
public final class AppStore {
    // MARK: - State Properties
    public var profile: UserProfile
    public var accounts: [Account]
    public var withdrawals: [WithdrawalRecord]
    public var converter: CurrencyConverter

    public var selectedTab: String = "cockpit"
    public var baseCurrency: CurrencyCode = .inr
    public var isPrivacyMaskActive: Bool = false
    public var isGemmaCopilotOpen: Bool = false
    public var appTheme: AppTheme = .system
    public var isRefreshingQuotes: Bool = false
    public var lastQuoteRefreshDate: Date = Date()

    // MARK: - Services & Calculators
    private let swrCalculator = SWRCalculator()
    private let guardrailCalculator = GuytonKlingerGuardrails()
    private let runwayCalculator = CashCushionRunway()
    private let formatter = CurrencyFormatter.shared

    // MARK: - Initialization
    public init(
        profile: UserProfile? = nil,
        accounts: [Account]? = nil,
        withdrawals: [WithdrawalRecord] = SampleData.withdrawals,
        converter: CurrencyConverter = CurrencyConverter()
    ) {
        let isCompletedInDefaults = UserDefaults.standard.bool(forKey: "firred.hasCompletedOnboarding")
        let resolvedProfile: UserProfile
        if let profile = profile {
            resolvedProfile = profile
        } else if isCompletedInDefaults {
            resolvedProfile = SampleData.profile
        } else {
            var p = SampleData.profile
            p.hasCompletedOnboarding = false
            resolvedProfile = p
        }

        let resolvedAccounts: [Account]
        if let accounts = accounts {
            resolvedAccounts = accounts
        } else if resolvedProfile.hasCompletedOnboarding {
            resolvedAccounts = SampleData.accounts
        } else {
            resolvedAccounts = []
        }

        self.profile = resolvedProfile
        self.accounts = resolvedAccounts
        self.withdrawals = withdrawals
        self.converter = converter
        self.baseCurrency = resolvedProfile.baseCurrency
    }

    // MARK: - Core Net Worth Calculations

    /// Total portfolio net worth converted to Indian Rupees (₹).
    public var totalNetWorthINR: Decimal {
        accounts.reduce(Decimal.zero) { sum, account in
            let nativeVal = account.totalBalanceNative
            let inrVal = converter.convert(amount: nativeVal, from: account.nativeCurrency, to: .inr)
            return sum + inrVal
        }
    }

    /// Total portfolio net worth converted to US Dollars ($).
    public var totalNetWorthUSD: Decimal {
        accounts.reduce(Decimal.zero) { sum, account in
            let nativeVal = account.totalBalanceNative
            let usdVal = converter.convert(amount: nativeVal, from: account.nativeCurrency, to: .usd)
            return sum + usdVal
        }
    }

    /// Total portfolio net worth in the currently active base currency.
    public var totalNetWorthInBaseCurrency: Decimal {
        baseCurrency == .inr ? totalNetWorthINR : totalNetWorthUSD
    }

    /// Liquid FIRE assets (Tiers 0 & 1: Instant Cash, Liquid Funds, Brokerage Stocks/ETFs).
    public var liquidNetWorthInBaseCurrency: Decimal {
        accounts
            .filter { $0.liquidityTier.isImmediatelyRealizable }
            .reduce(Decimal.zero) { sum, account in
                let nativeVal = account.totalBalanceNative
                let baseVal = converter.convert(amount: nativeVal, from: account.nativeCurrency, to: baseCurrency)
                return sum + baseVal
            }
    }

    /// Locked Sovereign & Pension assets (Tiers 2 & 3: PPF, NPS Tier 1, Locked FDs).
    public var lockedNetWorthInBaseCurrency: Decimal {
        accounts
            .filter { !$0.liquidityTier.isImmediatelyRealizable }
            .reduce(Decimal.zero) { sum, account in
                let nativeVal = account.totalBalanceNative
                let baseVal = converter.convert(amount: nativeVal, from: account.nativeCurrency, to: baseCurrency)
                return sum + baseVal
            }
    }

    /// Percentage of total portfolio that is immediately liquid for early retirement decumulation.
    public var liquidPercentage: Double {
        let total = totalNetWorthInBaseCurrency
        guard total > 0 else { return 0.0 }
        let ratio = (liquidNetWorthInBaseCurrency / total) * 100
        return NSDecimalNumber(decimal: ratio).doubleValue
    }

    // MARK: - Decumulation & Safe Withdrawal Rates

    /// Monthly baseline essential living expense converted to base currency.
    public var monthlyBaselineSpendingBase: Decimal {
        converter.convert(
            amount: profile.monthlyBaselineExpenseNative,
            from: profile.baseCurrency,
            to: baseCurrency
        )
    }

    /// Annualized baseline spending requirement.
    public var annualBaselineSpendingBase: Decimal {
        monthlyBaselineSpendingBase * 12
    }

    /// Current Annualized Withdrawal Rate (CWR) against liquid FIRE assets.
    public var currentWithdrawalRate: Double {
        swrCalculator.calculateCurrentWithdrawalRate(
            annualizedSpending: annualBaselineSpendingBase,
            totalLiquidNetWorth: liquidNetWorthInBaseCurrency
        )
    }

    /// Alias for current withdrawal rate percentage.
    public var currentSWR: Double {
        currentWithdrawalRate
    }

    /// Annualized spending in Indian Rupees (INR).
    public var annualSpendingINR: Decimal {
        converter.convert(amount: annualBaselineSpendingBase, from: baseCurrency, to: .inr)
    }

    /// Monthly essential baseline spending in Indian Rupees (INR).
    public var monthlyEssentialINR: Decimal {
        converter.convert(amount: monthlyBaselineSpendingBase, from: baseCurrency, to: .inr)
    }

    /// Maximum safe spending limit per year for the target SWR.
    public var safeSpendingLimitBase: Decimal {
        swrCalculator.calculateSafeSpendingLimit(
            targetSWRPercent: profile.targetSWRPercent,
            totalLiquidNetWorth: liquidNetWorthInBaseCurrency
        )
    }

    // MARK: - Cash Cushion Runway & SRR Defense

    /// Total Tier 0 instant cash and liquid buffer reserves in base currency.
    public var bucket1CashBase: Decimal {
        accounts
            .filter { $0.liquidityTier == .instant }
            .reduce(Decimal.zero) { sum, account in
                let nativeVal = account.totalBalanceNative
                let baseVal = converter.convert(amount: nativeVal, from: account.nativeCurrency, to: baseCurrency)
                return sum + baseVal
            }
    }

    /// Runway in months provided strictly by Bucket 1 cash reserves against essential living expenses.
    public var cashRunwayMonths: Double {
        runwayCalculator.calculateRunwayMonths(
            totalBucket1Cash: bucket1CashBase,
            monthlyEssentialSpending: monthlyBaselineSpendingBase
        )
    }

    // MARK: - Spending Burn Pace & Guardrails

    /// Total decumulation withdrawals executed year-to-date in base currency.
    public var ytdBurnBase: Decimal {
        withdrawals.reduce(Decimal.zero) { sum, record in
            let baseVal = converter.convert(amount: record.amountNative, from: record.currency, to: baseCurrency)
            return sum + baseVal
        }
    }

    /// Remaining spending cushion for the current calendar year before reaching safe cap.
    public var remainingSafeCushionBase: Decimal {
        max(Decimal.zero, safeSpendingLimitBase - ytdBurnBase)
    }

    /// Guyton-Klinger dynamic guardrail boundary status.
    public var guardrailStatus: GuardrailStatus {
        guardrailCalculator.evaluate(
            currentWithdrawalRate: currentWithdrawalRate,
            targetSWR: profile.targetSWRPercent,
            upperGuardrail: profile.upperGuardrailPercent,
            lowerGuardrail: profile.lowerGuardrailPercent
        )
    }

    // MARK: - Asset Allocation Slices

    /// Multi-jurisdiction portfolio allocation breakdown.
    public var assetAllocations: [AssetAllocationSlice] {
        let total = totalNetWorthInBaseCurrency
        guard total > 0 else { return [] }

        // 1. US Equities
        let usEquityAmt = accounts
            .filter { $0.primaryCategory == .usStockOrETF || $0.primaryCategory == .usRothIRA || $0.primaryCategory == .us401k }
            .reduce(Decimal.zero) { sum, acc in
                sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: baseCurrency)
            }
        let usEquityPct = NSDecimalNumber(decimal: (usEquityAmt / total) * 100).doubleValue

        // 2. Indian Direct MFs
        let inMFAmt = accounts
            .filter { $0.primaryCategory == .inMutualFundDirect || $0.primaryCategory == .inDirectEquity }
            .reduce(Decimal.zero) { sum, acc in
                sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: baseCurrency)
            }
        let inMFPct = NSDecimalNumber(decimal: (inMFAmt / total) * 100).doubleValue

        // 3. Indian Sovereign Debt & Gold
        let inSovAmt = accounts
            .filter { $0.primaryCategory == .inPPF || $0.primaryCategory == .inEPF || $0.primaryCategory == .inNPS || $0.primaryCategory == .inSGB }
            .reduce(Decimal.zero) { sum, acc in
                sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: baseCurrency)
            }
        let inSovPct = NSDecimalNumber(decimal: (inSovAmt / total) * 100).doubleValue

        // 4. Cash & Liquid Buffer
        let cashAmt = accounts
            .filter { $0.primaryCategory == .cashSavings || $0.primaryCategory == .usTreasuryBill }
            .reduce(Decimal.zero) { sum, acc in
                sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: baseCurrency)
            }
        let cashPct = NSDecimalNumber(decimal: (cashAmt / total) * 100).doubleValue

        return [
            AssetAllocationSlice(
                name: "🇺🇸 US Equities (VTI, QQQ, Brokerage & Roth)",
                category: .usStockOrETF,
                jurisdiction: .unitedStates,
                amountBase: usEquityAmt,
                percentage: usEquityPct,
                colorHex: "3b82f6"
            ),
            AssetAllocationSlice(
                name: "🇮🇳 India Direct Mutual Funds (AMFI NAVs)",
                category: .inMutualFundDirect,
                jurisdiction: .india,
                amountBase: inMFAmt,
                percentage: inMFPct,
                colorHex: "f97316"
            ),
            AssetAllocationSlice(
                name: "🇮🇳 Sovereign Debt (PPF 15y, EPF, SGB Gold)",
                category: .inPPF,
                jurisdiction: .india,
                amountBase: inSovAmt,
                percentage: inSovPct,
                colorHex: "f59e0b"
            ),
            AssetAllocationSlice(
                name: "🌐 Cash & T-Bills (Bucket 1 Runway Buffer)",
                category: .cashSavings,
                jurisdiction: .global,
                amountBase: cashAmt,
                percentage: cashPct,
                colorHex: "10b981"
            )
        ]
    }

    // MARK: - Actions & Mutations

    public func togglePrivacy() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isPrivacyMaskActive.toggle()
        }
    }

    public func setBaseCurrency(_ newCurrency: CurrencyCode) {
        guard baseCurrency != newCurrency else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            baseCurrency = newCurrency
        }
    }

    public func cycleTheme() {
        withAnimation {
            switch appTheme {
            case .system: appTheme = .light
            case .light: appTheme = .dark
            case .dark: appTheme = .system
            }
        }
    }

    public func toggleGemmaCopilot() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            isGemmaCopilotOpen.toggle()
        }
    }

    public func addWithdrawal(_ record: WithdrawalRecord) {
        withdrawals.insert(record, at: 0)
        persist()
    }

    public func completeOnboarding(profile: UserProfile, importedAccounts: [Account]) {
        var completedProfile = profile
        completedProfile.hasCompletedOnboarding = true
        self.profile = completedProfile
        if !importedAccounts.isEmpty {
            self.accounts = importedAccounts
        }
        self.baseCurrency = completedProfile.baseCurrency
        UserDefaults.standard.set(true, forKey: "firred.hasCompletedOnboarding")
        persist()
    }

    public func addAccount(_ account: Account) {
        accounts.append(account)
        persist()
    }

    public func updateProfile(_ newProfile: UserProfile) {
        self.profile = newProfile
        self.baseCurrency = newProfile.baseCurrency
        persist()
    }

    public func persist() {
        // Stub for persistence, later backed by SwiftData
    }

    public func refreshQuotes() {
        isRefreshingQuotes = true
        // Simulate local network quote update
        Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            self.lastQuoteRefreshDate = Date()
            self.isRefreshingQuotes = false
        }
    }

    // MARK: - Formatting Helpers

    public func formatMoney(_ amount: Decimal, in currency: CurrencyCode? = nil) -> String {
        let curr = currency ?? baseCurrency
        return formatter.format(amount, currency: curr, isMasked: isPrivacyMaskActive)
    }

    public func formatCompactMoney(_ amount: Decimal, in currency: CurrencyCode? = nil) -> String {
        let curr = currency ?? baseCurrency
        return formatter.formatCompact(amount, currency: curr, isMasked: isPrivacyMaskActive)
    }

    public func formatPercent(_ rate: Double, decimals: Int = 2) -> String {
        formatter.formatPercent(rate, decimals: decimals)
    }
}
