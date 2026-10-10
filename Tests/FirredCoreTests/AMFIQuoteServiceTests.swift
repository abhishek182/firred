import XCTest
@testable import FirredCore

final class AMFIQuoteServiceTests: XCTestCase {
    func testAMFITextParsing() {
        let sampleAMFIData = """
        Scheme Code;ISIN Div Payout/ ISIN Growth;ISIN Div Reinvestment;Scheme Name;Net Asset Value;Date
        120503;INF200K01UN7;INF200K01UO5;Parag Parikh Flexi Cap Fund - Direct Plan - Growth;78.4321;09-Oct-2026
        118989;INF179K01BE2;;HDFC Small Cap Fund - Direct Plan - Growth;142.1050;09-Oct-2026
        """

        let service = AMFIQuoteService()
        let parsed = service.parseAMFIText(sampleAMFIData)

        XCTAssertEqual(parsed.count, 2)
        XCTAssertNotNil(parsed["120503"])
        XCTAssertEqual(parsed["120503"]?.schemeName, "Parag Parikh Flexi Cap Fund - Direct Plan - Growth")
        XCTAssertEqual(parsed["120503"]?.netAssetValue, Decimal(string: "78.4321"))
    }
}
