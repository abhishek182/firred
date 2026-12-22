import SwiftUI
import AppKit
import Observation
import FirredCore

@Observable
@MainActor
public final class AppStore {
    // MARK: - State Properties
    public var profile: UserProfile
    public var accounts: [Account]
    public var withdrawals: [WithdrawalRecord]
    public var bankTransactions: [BankTransaction]
    public var statementImports: [StatementImportRecord]
    public var converter: CurrencyConverter

    public var selectedTab: String = "cockpit"
    public var baseCurrency: CurrencyCode = .inr
    public var isPrivacyMaskActive: Bool = false
    public var isGemmaCopilotOpen: Bool = false
    public var appTheme: AppTheme = .system {
        didSet {
            UserDefaults.standard.set(appTheme.rawValue, forKey: Self.appThemeKey)
            applyAppearance()
        }
    }
    public var isRefreshingQuotes: Bool = false
    public var lastQuoteRefreshDate: Date = Date()

    // MARK: - Services & Calculators
    private let swrCalculator = SWRCalculator()
    private let guardrailCalculator = GuytonKlingerGuardrails()
    private let runwayCalculator = CashCushionRunway()
    private let formatter = CurrencyFormatter.shared

    // MARK: - Local Persistence
    /// Folder holding the encrypted data file (shown in Settings).
    public static var storageDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Firred", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static let appThemeKey = "firred.appTheme"

    /// Nil when explicit values were passed in (previews), which then never touch the disk.
    private let dataStore: EncryptedDataStore?

    /// Why saved data couldn't be opened. While set, nothing is saved, so the file on disk stays as it was.
    public private(set) var storageProblem: DataStoreError?
    /// Message for the last failed save, until dismissed.
    public var saveErrorMessage: String?

    /// Files from an earlier version that are still unencrypted in the storage folder.
    public var plainTextFiles: [URL] { dataStore?.plainTextFiles ?? [] }

    private static var blankProfile: UserProfile {
        UserProfile(
            name: "",
            currentAge: 35,
            lifeExpectancyAge: 90,
            homeCountry: .india,
            baseCurrency: .inr,
            monthlyBaselineExpenseNative: Decimal.zero,
            activeJurisdictions: [.india],
            hasCompletedOnboarding: false,
            targetSWRPercent: 3.25,
            upperGuardrailPercent: 3.90,
            lowerGuardrailPercent: 2.60,
            cashCushionTargetMonths: 30,
            homeCountryInflationPercent: 6.0,
            isGemmaAIEnabled: true
        )
    }

    // MARK: - Initialization
    public init(
        profile: UserProfile? = nil,
        accounts: [Account]? = nil,
        withdrawals: [WithdrawalRecord]? = nil,
        bankTransactions: [BankTransaction]? = nil,
        statementImports: [StatementImportRecord]? = nil,
        converter: CurrencyConverter = CurrencyConverter()
    ) {
        // 1. If explicit profile/accounts provided (previews, test suites), use them directly
        if let explicitProfile = profile, let explicitAccounts = accounts {
            self.profile = explicitProfile
            self.accounts = explicitAccounts
            self.withdrawals = withdrawals ?? []
            self.bankTransactions = bankTransactions ?? []
            self.statementImports = statementImports ?? []
            self.converter = converter
            self.baseCurrency = explicitProfile.baseCurrency
            self.dataStore = nil
            return
        }

        // 2. Otherwise load strictly from user's local persistent storage (zero pre-populated mock data)
        let dataStore = EncryptedDataStore(directory: Self.storageDirectory)
        var loaded: FirredSnapshot?
        var problem: DataStoreError?
        do {
            loaded = try dataStore.load()
        } catch {
            problem = Self.storageError(from: error)
        }
        // Fresh installation or unfinished onboarding: strictly empty data, onboarding sheet presented
        let snapshot = Self.usableSnapshot(loaded)
        self.dataStore = dataStore
        self.storageProblem = problem
        self.profile = snapshot.profile
        self.accounts = snapshot.accounts
        self.withdrawals = snapshot.withdrawals
        self.bankTransactions = snapshot.bankTransactions
        self.statementImports = snapshot.statementImports
        self.baseCurrency = snapshot.profile.baseCurrency

        self.converter = converter

        if let savedThemeRaw = UserDefaults.standard.string(forKey: Self.appThemeKey),
           let savedTheme = AppTheme(rawValue: savedThemeRaw) {
            self.appTheme = savedTheme
        }
        repairTwoDigitYearDates()
        applyAppearance()
        Self.removeStagedStatements()
    }

    public func applyAppearance() {
        NSApp?.appearance = appTheme.nsAppearance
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

    // MARK: - Global Jurisdiction & Liquidity Tier Breakdowns

    /// Total assets held in the user's configured home country jurisdiction (in base currency).
    public var domesticAssetsBase: Decimal {
        let home = profile.homeCountry
        return accounts.reduce(Decimal.zero) { sum, account in
            if account.manualBalanceNative != nil || account.holdings.isEmpty {
                guard account.jurisdiction == home else { return sum }
                return sum + converter.convert(amount: account.totalBalanceNative, from: account.nativeCurrency, to: baseCurrency)
            } else {
                let matching = account.holdings
                    .filter { $0.jurisdiction == home }
                    .reduce(Decimal.zero) { hSum, h in
                        hSum + converter.convert(amount: h.marketValueNative, from: h.nativeCurrency, to: baseCurrency)
                    }
                return sum + matching
            }
        }
    }

    /// Total assets held offshore outside the user's home country jurisdiction (in base currency).
    public var offshoreAssetsBase: Decimal {
        max(Decimal.zero, totalNetWorthInBaseCurrency - domesticAssetsBase)
    }

    public var domesticPercentage: Double {
        let total = totalNetWorthInBaseCurrency
        guard total > 0 else { return 0.0 }
        return NSDecimalNumber(decimal: (domesticAssetsBase / total) * 100).doubleValue
    }

    public var offshorePercentage: Double {
        let total = totalNetWorthInBaseCurrency
        guard total > 0 else { return 0.0 }
        return NSDecimalNumber(decimal: (offshoreAssetsBase / total) * 100).doubleValue
    }

    /// Total balance in base currency for a specific liquidity tier.
    public func balanceInBaseCurrency(forTier tier: LiquidityTier) -> Decimal {
        accounts
            .filter { $0.liquidityTier == tier }
            .reduce(Decimal.zero) { sum, account in
                sum + converter.convert(amount: account.totalBalanceNative, from: account.nativeCurrency, to: baseCurrency)
            }
    }

    /// Percentage of total portfolio in a specific liquidity tier.
    public func percentage(forTier tier: LiquidityTier) -> Double {
        let total = totalNetWorthInBaseCurrency
        guard total > 0 else { return 0.0 }
        let tierBalance = balanceInBaseCurrency(forTier: tier)
        return NSDecimalNumber(decimal: (tierBalance / total) * 100).doubleValue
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

    /// Annualized actual spending based on tracked withdrawals (falls back to baseline when empty).
    public var annualizedActualSpendBase: Decimal {
        swrCalculator.calculateAnnualizedActualSpend(
            withdrawals: spendWithdrawals,
            fallbackAnnualBaseline: annualBaselineSpendingBase,
            converter: converter,
            baseCurrency: baseCurrency
        )
    }

    /// Trailing 12-month actual spending in base currency.
    public var trailing12MonthSpendBase: Decimal {
        swrCalculator.calculateTrailing12MonthSpend(
            withdrawals: spendWithdrawals,
            converter: converter,
            baseCurrency: baseCurrency
        )
    }

    /// Current Annualized Withdrawal Rate (CWR) against liquid FIRE assets using actual tracked spend.
    public var currentWithdrawalRate: Double {
        swrCalculator.calculateCurrentWithdrawalRate(
            annualizedSpending: annualizedActualSpendBase,
            totalLiquidNetWorth: liquidNetWorthInBaseCurrency
        )
    }

    /// Baseline planned withdrawal rate from profile monthly budget.
    public var baselineWithdrawalRate: Double {
        swrCalculator.calculateCurrentWithdrawalRate(
            annualizedSpending: annualBaselineSpendingBase,
            totalLiquidNetWorth: liquidNetWorthInBaseCurrency
        )
    }

    /// Maximum safe monthly spending limit based on target SWR.
    public var monthlySafeLimitBase: Decimal {
        safeSpendingLimitBase / 12
    }

    /// Total actual spend in the current calendar month in base currency.
    public var currentMonthSpendBase: Decimal {
        let cal = Calendar.current
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        return spendWithdrawals
            .filter { cal.dateComponents([.year, .month], from: $0.date) == comps }
            .reduce(Decimal.zero) { sum, record in
                sum + converter.convert(amount: record.amountNative, from: record.currency, to: baseCurrency)
            }
    }

    /// Savings/checking accounts tracked for monthly cashflow reconciliation.
    public var savingsAccounts: [Account] {
        accounts.filter { $0.primaryCategory == .cashSavings || $0.liquidityTier == .instant }
    }

    /// Month whose statements the monthly check-in asks for (last calendar month).
    public var checkInStatementMonth: Date {
        StatementCheckIn.dueMonth(asOf: Date())
    }

    /// Savings accounts that already have a statement for the check-in month (or later).
    public var checkInImportedAccountIds: Set<UUID> {
        StatementCheckIn.importedAccountIds(statementImports, asOf: Date())
            .intersection(savingsAccounts.map(\.id))
    }

    /// True when the monthly check-in day has arrived and at least one savings account lacks last month's statement.
    public var isMonthlyCheckInDue: Bool {
        guard !savingsAccounts.isEmpty else { return false }
        let day = Calendar.current.component(.day, from: Date())
        guard day >= profile.monthlyCheckInDay else { return false }
        let imported = checkInImportedAccountIds
        return savingsAccounts.contains { !imported.contains($0.id) }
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
        swrCalculator.calculateYearToDateSpend(
            withdrawals: spendWithdrawals,
            converter: converter,
            baseCurrency: baseCurrency
        )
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
            lowerGuardrail: profile.lowerGuardrailPercent,
            isCapitalPreservationEnabled: profile.isCapitalPreservationEnabled,
            isProsperityRuleEnabled: profile.isProsperityRuleEnabled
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

        // 5. Real Estate Equity (if present)
        let realEstateAmt = accounts
            .filter { $0.primaryCategory == .realEstate }
            .reduce(Decimal.zero) { sum, acc in
                sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: baseCurrency)
            }
        let realEstatePct = NSDecimalNumber(decimal: (realEstateAmt / total) * 100).doubleValue

        var slices = [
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

        if realEstateAmt > 0 {
            slices.append(
                AssetAllocationSlice(
                    name: "🏠 Real Estate (Illiquid Equity)",
                    category: .realEstate,
                    jurisdiction: profile.homeCountry,
                    amountBase: realEstateAmt,
                    percentage: realEstatePct,
                    colorHex: "8b5cf6"
                )
            )
        }

        return slices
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
        withdrawals.sort { $0.date > $1.date }
        persist()
    }

    public func updateWithdrawal(_ record: WithdrawalRecord) {
        if let index = withdrawals.firstIndex(where: { $0.id == record.id }) {
            withdrawals[index] = record
            withdrawals.sort { $0.date > $1.date }
            persist()
        }
    }

    public func deleteWithdrawal(id: UUID) {
        withdrawals.removeAll { $0.id == id }
        persist()
    }

    /// Commits a reviewed savings bank statement import:
    /// 1. Updates the account's closing balance,
    /// 2. Persists classified `BankTransaction`s & `StatementImportRecord`,
    /// 3. Upserts consolidated `WithdrawalRecord`s per ExpenseType (excluding self-transfers & investments).
    public func commitBankStatementImport(
        accountId: UUID,
        closingBalanceNative: Decimal?,
        openingBalanceNative: Decimal?,
        statementMonth: Date,
        fileName: String,
        extractedTransactions: [ExtractedBankTransaction]
    ) {
        guard let accountIndex = accounts.firstIndex(where: { $0.id == accountId }) else { return }
        let account = accounts[accountIndex]
        let cal = Calendar.current
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: statementMonth)) ?? statementMonth

        // Remove any prior import for the same account + month so re-uploading is idempotent
        let priorImportIds = Set(
            statementImports
                .filter { $0.accountId == accountId && cal.isDate($0.statementMonth, equalTo: monthStart, toGranularity: .month) }
                .map { $0.id }
        )
        if !priorImportIds.isEmpty {
            statementImports.removeAll { priorImportIds.contains($0.id) }
            bankTransactions.removeAll { priorImportIds.contains($0.statementImportId) }
            withdrawals.removeAll { $0.statementImportId.map { priorImportIds.contains($0) } ?? false }
        }

        if let closingBalanceNative {
            accounts[accountIndex].manualBalanceNative = closingBalanceNative
        }

        let importId = UUID()
        var totalSpendBase = Decimal.zero
        var totalExcludedBase = Decimal.zero
        var totalInflowsBase = Decimal.zero

        let persistedTransactions: [BankTransaction] = extractedTransactions.map { tx in
            let baseAmount = converter.convert(amount: tx.amountNative, from: account.nativeCurrency, to: baseCurrency)
            if tx.direction == .credit {
                totalInflowsBase += baseAmount
            } else if tx.isExcludedFromSpend {
                totalExcludedBase += baseAmount
            } else {
                totalSpendBase += baseAmount
            }
            return BankTransaction(
                accountId: account.id,
                accountName: account.name,
                date: tx.date,
                narration: tx.narration,
                merchantOrCounterparty: tx.merchantOrCounterparty,
                amountNative: tx.amountNative,
                currency: account.nativeCurrency,
                amountInBaseCurrency: baseAmount,
                direction: tx.direction,
                channel: tx.channel,
                spendCategory: tx.spendCategory,
                isExcludedFromSpend: tx.isExcludedFromSpend,
                statementImportId: importId
            )
        }

        let importRecord = StatementImportRecord(
            id: importId,
            accountId: account.id,
            accountName: account.name,
            statementMonth: monthStart,
            fileName: fileName,
            openingBalanceNative: openingBalanceNative,
            closingBalanceNative: closingBalanceNative,
            currency: account.nativeCurrency,
            totalSpendBase: totalSpendBase,
            totalExcludedTransfersBase: totalExcludedBase,
            totalInflowsBase: totalInflowsBase,
            transactionCount: persistedTransactions.count
        )

        statementImports.insert(importRecord, at: 0)
        bankTransactions.insert(contentsOf: persistedTransactions, at: 0)
        bankTransactions.sort { $0.date > $1.date }

        rebuildSpendRecords(forImport: importId)
        reconcileCashflow()
        profile.lastMonthlyCheckInDate = Date()
        persist()
    }

    /// Earlier statement imports could save "dd-MM-yy" dates as year 26 AD; move those into 2000s and persist.
    private func repairTwoDigitYearDates() {
        let fix = { (d: Date) in StatementDate.fixingTwoDigitYear(d) }
        var changed = false
        for i in statementImports.indices where fix(statementImports[i].statementMonth) != statementImports[i].statementMonth {
            statementImports[i].statementMonth = fix(statementImports[i].statementMonth)
            changed = true
        }
        for i in bankTransactions.indices where fix(bankTransactions[i].date) != bankTransactions[i].date {
            bankTransactions[i].date = fix(bankTransactions[i].date)
            changed = true
        }
        for i in withdrawals.indices where fix(withdrawals[i].date) != withdrawals[i].date {
            withdrawals[i].date = fix(withdrawals[i].date)
            changed = true
        }
        guard changed else { return }
        bankTransactions.sort { $0.date > $1.date }
        persist()
    }

    // MARK: - Transfer matching

    /// Names that mark a narration as the user's own account.
    private var selfTransferHints: [String] {
        let name = profile.name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? [] : [name]
    }

    /// Cross-account view of every imported bank row: own transfers paired, credits tagged
    /// as portfolio withdrawal, dividend, interest or other inflow.
    public var cashflowClassification: CashflowClassification {
        TransferMatcher(selfHints: selfTransferHints).classify(bankTransactions)
    }

    /// Ledger records that represent spending. Portfolio withdrawals are money moving, not money spent.
    public var spendWithdrawals: [WithdrawalRecord] {
        withdrawals.filter { $0.sourceKind != .portfolioWithdrawal }
    }

    /// Re-runs transfer matching over all imported statements:
    /// debits paired with a credit in another account become excluded self-transfers (and their month's
    /// spend records are rebuilt), and credits from the portfolio are logged as portfolio withdrawals.
    func reconcileCashflow() {
        let classification = cashflowClassification
        let pairedDebits = Set(classification.matches.map(\.debitId))
        var touchedImports = Set<UUID>()
        for i in bankTransactions.indices where pairedDebits.contains(bankTransactions[i].id) {
            guard !bankTransactions[i].isExcludedFromSpend || bankTransactions[i].spendCategory != .selfTransfer else { continue }
            bankTransactions[i].spendCategory = .selfTransfer
            bankTransactions[i].isExcludedFromSpend = true
            touchedImports.insert(bankTransactions[i].statementImportId)
        }
        for importId in touchedImports { rebuildSpendRecords(forImport: importId) }

        withdrawals.removeAll { $0.sourceKind == .portfolioWithdrawal }
        let accountsById = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
        for tx in bankTransactions where tx.direction == .credit && classification.role(of: tx.id) == .portfolioWithdrawal {
            withdrawals.append(WithdrawalRecord(
                date: tx.date,
                amountNative: tx.amountNative,
                currency: tx.currency,
                amountInBaseCurrency: converter.convert(amount: tx.amountNative, from: tx.currency, to: baseCurrency),
                sourceAccountId: tx.accountId,
                sourceAccountName: tx.accountName,
                sourceJurisdiction: accountsById[tx.accountId]?.jurisdiction ?? profile.homeCountry,
                expenseType: .essentialBaseline,
                category: "Portfolio withdrawal",
                notes: tx.merchantOrCounterparty,
                sourceKind: .portfolioWithdrawal,
                statementImportId: tx.statementImportId
            ))
        }
        withdrawals.sort { $0.date > $1.date }
    }

    /// Replaces one statement import's spend records: true spend debits grouped by ExpenseType.
    private func rebuildSpendRecords(forImport importId: UUID) {
        guard let importRecord = statementImports.first(where: { $0.id == importId }) else { return }
        withdrawals.removeAll { $0.statementImportId == importId && $0.sourceKind == .bankStatementImport }

        let account = accounts.first { $0.id == importRecord.accountId }
        let spendDebits = bankTransactions.filter {
            $0.statementImportId == importId && $0.direction == .debit && !$0.isExcludedFromSpend
        }
        if let i = statementImports.firstIndex(where: { $0.id == importId }) {
            let rows = bankTransactions.filter { $0.statementImportId == importId && $0.direction == .debit }
            statementImports[i].totalSpendBase = rows.filter { !$0.isExcludedFromSpend }.reduce(Decimal.zero) { $0 + $1.amountInBaseCurrency }
            statementImports[i].totalExcludedTransfersBase = rows.filter(\.isExcludedFromSpend).reduce(Decimal.zero) { $0 + $1.amountInBaseCurrency }
        }
        let grouped = Dictionary(grouping: spendDebits) { $0.spendCategory.expenseType }
        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "MMM yyyy"
        let monthLabel = monthFormatter.string(from: importRecord.statementMonth)

        for (expenseType, txs) in grouped {
            let sumNative = txs.reduce(Decimal.zero) { $0 + $1.amountNative }
            guard sumNative > 0 else { continue }
            let topCategories = Dictionary(grouping: txs) { $0.spendCategory.displayName }
                .sorted { $0.value.count > $1.value.count }
                .prefix(2)
                .map { $0.key }
                .joined(separator: ", ")

            withdrawals.append(WithdrawalRecord(
                date: importRecord.statementMonth,
                amountNative: sumNative,
                currency: importRecord.currency,
                amountInBaseCurrency: converter.convert(amount: sumNative, from: importRecord.currency, to: baseCurrency),
                sourceAccountId: importRecord.accountId,
                sourceAccountName: importRecord.accountName,
                sourceJurisdiction: account?.jurisdiction ?? profile.homeCountry,
                expenseType: expenseType,
                category: "\(monthLabel) • \(topCategories)",
                notes: "Imported from \(importRecord.fileName) (\(txs.count) txns)",
                sourceKind: .bankStatementImport,
                statementImportId: importId
            ))
        }
        withdrawals.sort { $0.date > $1.date }
    }

    public func completeOnboarding(profile: UserProfile, importedAccounts: [Account]) {
        var completedProfile = profile
        completedProfile.hasCompletedOnboarding = true
        self.profile = completedProfile
        self.accounts = importedAccounts
        self.withdrawals = []
        self.baseCurrency = completedProfile.baseCurrency
        UserDefaults.standard.set(true, forKey: "firred.hasCompletedOnboarding")
        persist()
    }

    public func addAccount(_ account: Account) {
        accounts.append(account)
        persist()
    }

    public func updateAccount(_ account: Account) {
        if let index = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[index] = account
            persist()
        }
    }

    public func deleteAccount(id: UUID) {
        accounts.removeAll { $0.id == id }
        persist()
    }

    public func addHolding(_ holding: Holding, toAccountId accountId: UUID) {
        if let index = accounts.firstIndex(where: { $0.id == accountId }) {
            accounts[index].holdings.append(holding)
            persist()
        }
    }

    public func updateHolding(_ holding: Holding, inAccountId accountId: UUID) {
        if let accountIndex = accounts.firstIndex(where: { $0.id == accountId }),
           let holdingIndex = accounts[accountIndex].holdings.firstIndex(where: { $0.id == holding.id }) {
            accounts[accountIndex].holdings[holdingIndex] = holding
            persist()
        }
    }

    public func deleteHolding(id holdingId: UUID, fromAccountId accountId: UUID) {
        if let accountIndex = accounts.firstIndex(where: { $0.id == accountId }) {
            accounts[accountIndex].holdings.removeAll { $0.id == holdingId }
            persist()
        }
    }

    public func updateProfile(_ newProfile: UserProfile) {
        self.profile = newProfile
        self.baseCurrency = newProfile.baseCurrency
        persist()
    }

    private var snapshot: FirredSnapshot {
        FirredSnapshot(
            profile: profile,
            accounts: accounts,
            withdrawals: withdrawals,
            bankTransactions: bankTransactions,
            statementImports: statementImports
        )
    }

    public func persist() {
        guard let dataStore, storageProblem == nil else { return }
        do {
            try dataStore.save(snapshot)
            saveErrorMessage = nil
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private static func usableSnapshot(_ loaded: FirredSnapshot?) -> FirredSnapshot {
        guard let loaded, loaded.profile.hasCompletedOnboarding else { return FirredSnapshot(profile: blankProfile) }
        return loaded
    }

    private static func storageError(from error: Error) -> DataStoreError {
        error as? DataStoreError ?? .unreadable
    }

    private func apply(_ snapshot: FirredSnapshot) {
        profile = snapshot.profile
        accounts = snapshot.accounts
        withdrawals = snapshot.withdrawals
        bankTransactions = snapshot.bankTransactions
        statementImports = snapshot.statementImports
        baseCurrency = snapshot.profile.baseCurrency
    }

    /// Tries to open the saved data again, for example after allowing Keychain access.
    public func retryLoad() {
        guard let dataStore else { return }
        do {
            let loaded = try dataStore.load()
            storageProblem = nil
            apply(Self.usableSnapshot(loaded))
            repairTwoDigitYearDates()
        } catch {
            storageProblem = Self.storageError(from: error)
        }
    }

    /// Replaces all data and saves it. A data file that couldn't be opened is kept under another name.
    public func replaceAllData(with snapshot: FirredSnapshot) throws {
        try dataStore?.replace(with: snapshot)
        storageProblem = nil
        saveErrorMessage = nil
        apply(snapshot)
        repairTwoDigitYearDates()
    }

    /// Leaves data that can't be opened behind and restarts setup.
    public func startOver() throws {
        try replaceAllData(with: FirredSnapshot(profile: Self.blankProfile))
    }

    /// Encrypts everything with a passphrase. Runs off the main actor because key derivation is slow by design.
    public func makeBackup(passphrase: String) async throws -> Data {
        let snapshot = self.snapshot
        return try await Task.detached { try BackupFile.seal(snapshot, passphrase: passphrase) }.value
    }

    /// Onboarding copies statements here and removes them when it finishes; quitting midway leaves them behind.
    private static func removeStagedStatements() {
        try? FileManager.default.removeItem(at: storageDirectory.appendingPathComponent("staging", isDirectory: true))
    }

    public func resetAllData() {
        do {
            try dataStore?.erase()
        } catch {
            saveErrorMessage = "Some data couldn't be deleted. \(error.localizedDescription)"
            return
        }
        Self.removeStagedStatements()
        UserDefaults.standard.removeObject(forKey: "firred.hasCompletedOnboarding")
        storageProblem = nil
        saveErrorMessage = nil
        apply(FirredSnapshot(profile: Self.blankProfile))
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
