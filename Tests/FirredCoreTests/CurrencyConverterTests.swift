import XCTest
@testable import FirredCore

final class CurrencyConverterTests: XCTestCase {
    func testCurrencyConversion() {
        let converter = CurrencyConverter(ratesRelativeToUSD: [
            .usd: 1.0,
            .inr: 83.0,
            .eur: 0.92
        ])

        // 100 USD to INR -> 8300 INR
        let inrAmount = converter.convert(amount: Decimal(100), from: .usd, to: .inr)
        XCTAssertEqual(inrAmount, Decimal(8300))

        // Same currency conversion
        let usdAmount = converter.convert(amount: Decimal(500), from: .usd, to: .usd)
        XCTAssertEqual(usdAmount, Decimal(500))
    }
}
