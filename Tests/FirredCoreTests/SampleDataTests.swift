import XCTest
@testable import FirredCore

final class SampleDataTests: XCTestCase {
    func testSampleDataIntegrity() {
        let profile = SampleData.profile
        XCTAssertEqual(profile.name, "Abhishek")
        XCTAssertEqual(profile.currentAge, 37)
        XCTAssertEqual(profile.horizonYears, 58)

        let accounts = SampleData.accounts
        XCTAssertFalse(accounts.isEmpty)

        let totalHoldings = accounts.flatMap { $0.holdings }
        XCTAssertFalse(totalHoldings.isEmpty)

        let withdrawals = SampleData.withdrawals
        XCTAssertEqual(withdrawals.count, 3)

        // Verify currency converter converts between INR and USD
        let converter = CurrencyConverter()
        let inrNetWorth = accounts.reduce(Decimal.zero) { sum, acc in
            sum + converter.convert(amount: acc.totalBalanceNative, from: acc.nativeCurrency, to: .inr)
        }
        XCTAssertGreaterThan(inrNetWorth, Decimal(200_000_000)) // > ₹20 Cr
    }

    func testManualAccountBalanceOverrideAndCodable() throws {
        let holding = Holding(
            symbolOrIdentifier: "INFY",
            name: "Infosys",
            jurisdiction: .india,
            nativeCurrency: .inr,
            category: .inDirectEquity,
            quantity: 10,
            averageCostBasisNative: 1500,
            currentPriceNative: 1800
        )
        var account = Account(
            name: "Zerodha Holdings",
            institution: "Zerodha",
            jurisdiction: .india,
            nativeCurrency: .inr,
            primaryCategory: .inDirectEquity,
            liquidityTier: .standardT3,
            holdings: [holding],
            manualBalanceNative: nil
        )
        XCTAssertEqual(account.totalBalanceNative, Decimal(18_000))

        account.manualBalanceNative = Decimal(1_500_000)
        XCTAssertEqual(account.totalBalanceNative, Decimal(1_500_000))

        let encoded = try JSONEncoder().encode(account)
        let decoded = try JSONDecoder().decode(Account.self, from: encoded)
        XCTAssertEqual(decoded.manualBalanceNative, Decimal(1_500_000))
        XCTAssertEqual(decoded.totalBalanceNative, Decimal(1_500_000))
    }
}
