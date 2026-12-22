import XCTest
@testable import FirredCore

final class MetricCorrectnessTests: XCTestCase {
    private let entryRates = CurrencyConverter(ratesRelativeToUSD: [.usd: 1, .inr: 80, .eur: Decimal(string: "0.5")!])
    private let laterRates = CurrencyConverter(ratesRelativeToUSD: [.usd: 1, .inr: 100, .eur: Decimal(string: "0.5")!])
    private let day = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15))!

    /// $1,000 logged at ₹80 = ₹80,000.
    private func usdRecord(base: CurrencyCode? = .inr, date: Date? = nil) -> WithdrawalRecord {
        WithdrawalRecord(
            date: date ?? day, amountNative: 1_000, currency: .usd, amountInBaseCurrency: 80_000,
            recordedBaseCurrency: base, sourceAccountId: UUID(), sourceAccountName: "Schwab",
            sourceJurisdiction: .unitedStates, expenseType: .essentialBaseline, category: "Living"
        )
    }

    private func account(
        _ balance: Decimal, _ currency: CurrencyCode, tier: LiquidityTier, liquid: Bool
    ) -> Account {
        Account(
            name: "A", institution: "", jurisdiction: .global, nativeCurrency: currency,
            primaryCategory: .other, liquidityTier: tier, isLiquidForFIRE: liquid, manualBalanceNative: balance
        )
    }

    // MARK: - Spend keeps its entry-time rate

    func testSpendMetricsUseRateStoredAtEntry() {
        let calc = SWRCalculator()
        let records = [usdRecord()]
        XCTAssertEqual(calc.calculateYearToDateSpend(
            withdrawals: records, asOf: day, converter: laterRates, baseCurrency: .inr), 80_000)
        XCTAssertEqual(calc.calculateTrailing12MonthSpend(
            withdrawals: records, asOf: day, converter: laterRates, baseCurrency: .inr), 80_000)
        XCTAssertEqual(calc.calculateAnnualizedActualSpend(
            withdrawals: records, asOf: day, fallbackAnnualBaseline: 0, converter: laterRates, baseCurrency: .inr), 960_000)
    }

    func testYearToDateExcludesOtherYearsAndFutureDates() {
        let cal = Calendar.current
        let dates = [
            DateComponents(year: 2025, month: 12, day: 31), DateComponents(year: 2026, month: 1, day: 1),
            DateComponents(year: 2026, month: 6, day: 16)
        ].map { cal.date(from: $0)! }
        let ytd = SWRCalculator().calculateYearToDateSpend(
            withdrawals: dates.map { usdRecord(date: $0) }, asOf: day, converter: laterRates, baseCurrency: .inr)
        XCTAssertEqual(ytd, 80_000)
    }

    func testAmountInOtherDisplayCurrencies() {
        let record = usdRecord()
        XCTAssertEqual(record.amount(in: .usd, converter: laterRates), 1_000, "native amount is exact")
        // Neither native nor base: recorded ₹80,000 at the current rate = $800 = €400.
        XCTAssertEqual(record.amount(in: .eur, converter: laterRates), 400)
    }

    func testRecordWithoutRecordedBaseConvertsNativeAmount() {
        XCTAssertEqual(usdRecord(base: nil).amount(in: .inr, converter: laterRates), 100_000)
    }

    func testEditingKeepsEntryRate() {
        let record = usdRecord()
        XCTAssertEqual(record.baseAmount(forEditedAmount: 1_000, currency: .usd, base: .inr), 80_000)
        XCTAssertEqual(record.baseAmount(forEditedAmount: 500, currency: .usd, base: .inr), 40_000)
        XCTAssertNil(record.baseAmount(forEditedAmount: 500, currency: .eur, base: .inr))
        XCTAssertNil(record.baseAmount(forEditedAmount: 500, currency: .usd, base: .usd))
    }

    // MARK: - Saved data from before recordedBaseCurrency

    func testLegacyWithdrawalDecodesAndBackfills() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(
            with: JSONEncoder().encode(usdRecord())) as? [String: Any])
        json.removeValue(forKey: "recordedBaseCurrency")
        json["amountInBaseCurrency"] = 1_000 // saved while the app was showing USD
        var record = try JSONDecoder().decode(
            WithdrawalRecord.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(record.recordedBaseCurrency)

        record.backfillRecordedBase(.inr, converter: entryRates)
        XCTAssertEqual(record.recordedBaseCurrency, .inr)
        XCTAssertEqual(record.amountInBaseCurrency, 80_000)

        record.backfillRecordedBase(.inr, converter: laterRates)
        XCTAssertEqual(record.amountInBaseCurrency, 80_000, "already fixed, must not move")
    }

    func testLegacyBankTransactionDecodes() throws {
        let tx = BankTransaction(
            accountId: UUID(), accountName: "HDFC", date: day, narration: "UPI", amountNative: 500, currency: .inr,
            amountInBaseCurrency: 500, recordedBaseCurrency: .inr, direction: .debit, channel: .upi,
            spendCategory: .otherSpend, statementImportId: UUID()
        )
        let data = try JSONEncoder().encode(tx)
        XCTAssertEqual(try JSONDecoder().decode(BankTransaction.self, from: data), tx)

        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "recordedBaseCurrency")
        let legacy = try JSONDecoder().decode(
            BankTransaction.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(legacy.recordedBaseCurrency)
    }

    // MARK: - Net worth

    func testNetWorthInEveryBaseCurrency() {
        let accounts = [
            account(8_000, .inr, tier: .instant, liquid: true),
            account(100, .usd, tier: .standardT3, liquid: true)
        ]
        let calc = NetWorthCalculator()
        XCTAssertEqual(calc.total(accounts, in: .inr, converter: entryRates), 16_000)
        XCTAssertEqual(calc.total(accounts, in: .usd, converter: entryRates), 200)
        XCTAssertEqual(calc.total(accounts, in: .eur, converter: entryRates), 100)
    }

    func testLiquidFlagOverridesTier() {
        let accounts = [
            account(100, .usd, tier: .instant, liquid: true),
            account(20, .usd, tier: .instant, liquid: false),     // cash set aside
            account(3, .usd, tier: .penaltyOrConditional, liquid: true), // 401(k) now accessible
            account(4_000, .usd, tier: .locked, liquid: false)
        ]
        let calc = NetWorthCalculator()
        XCTAssertEqual(calc.liquid(accounts, in: .usd, converter: entryRates), 103)
        XCTAssertEqual(calc.locked(accounts, in: .usd, converter: entryRates), 4_020)
        XCTAssertEqual(calc.bucket1Cash(accounts, in: .usd, converter: entryRates), 100)
    }
}
