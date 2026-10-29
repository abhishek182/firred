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
}
