import XCTest
@testable import FirredCore

final class RealEstateAssetTests: XCTestCase {

    func testNetEquityAndValuationMetrics() {
        let property = RealEstateAsset(
            name: "Indiranagar Apartment",
            propertyType: .rentalProperty,
            location: "Bengaluru, India",
            jurisdiction: .india,
            nativeCurrency: .inr,
            estimatedMarketValueNative: Decimal(20_000_000),
            mortgageBalanceNative: Decimal(5_000_000),
            purchasePriceNative: Decimal(14_000_000),
            annualRentalIncomeNative: Decimal(600_000)
        )

        XCTAssertEqual(property.netEquityNative, Decimal(15_000_000))
        XCTAssertEqual(property.details.loanToValuePercent, 25.0, accuracy: 0.01)
        XCTAssertEqual(property.details.grossRentalYieldPercent ?? 0.0, 3.0, accuracy: 0.01)
    }

    func testUnderwaterMortgageClampsNetEquityToZero() {
        let property = RealEstateAsset(
            name: "Underwater Condo",
            propertyType: .vacationHome,
            jurisdiction: .unitedStates,
            nativeCurrency: .usd,
            estimatedMarketValueNative: Decimal(400_000),
            mortgageBalanceNative: Decimal(450_000)
        )

        XCTAssertEqual(property.netEquityNative, Decimal.zero)
        XCTAssertEqual(property.details.loanToValuePercent, 112.5, accuracy: 0.01)
        XCTAssertNil(property.details.grossRentalYieldPercent)
    }

    func testToAccountConversionAndLiquidityDefaults() {
        let property = RealEstateAsset(
            name: "Primary Residence",
            propertyType: .primaryResidence,
            location: "Pune",
            jurisdiction: .india,
            nativeCurrency: .inr,
            estimatedMarketValueNative: Decimal(12_000_000),
            mortgageBalanceNative: Decimal(2_000_000),
            purchasePriceNative: Decimal(9_500_000)
        )

        let account = property.toAccount()

        XCTAssertEqual(account.id, property.id)
        XCTAssertEqual(account.name, "Primary Residence")
        XCTAssertEqual(account.institution, "Pune")
        XCTAssertEqual(account.jurisdiction, .india)
        XCTAssertEqual(account.nativeCurrency, .inr)
        XCTAssertEqual(account.primaryCategory, .realEstate)
        XCTAssertEqual(account.liquidityTier, .locked)
        XCTAssertFalse(account.isLiquidForFIRE)
        XCTAssertFalse(account.liquidityTier.isImmediatelyRealizable)
        XCTAssertEqual(account.totalBalanceNative, Decimal(10_000_000))
        XCTAssertEqual(account.holdings.count, 1)
        XCTAssertEqual(account.holdings.first?.averageCostBasisNative, Decimal(9_500_000))
        XCTAssertEqual(account.holdings.first?.currentPriceNative, Decimal(10_000_000))
        XCTAssertEqual(account.realEstateDetails?.propertyType, .primaryResidence)
        XCTAssertEqual(account.realEstateDetails?.mortgageBalanceNative, Decimal(2_000_000))
    }

    func testAccountCodableRoundTripWithAndWithoutRealEstateDetails() throws {
        let property = RealEstateAsset(
            name: "Austin Rental",
            propertyType: .rentalProperty,
            location: "Austin, TX",
            jurisdiction: .unitedStates,
            nativeCurrency: .usd,
            estimatedMarketValueNative: Decimal(550_000),
            mortgageBalanceNative: Decimal(200_000),
            purchasePriceNative: Decimal(480_000),
            annualRentalIncomeNative: Decimal(33_000),
            notes: "Long-term tenant"
        ).toAccount()

        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let data = try encoder.encode(property)
        let decoded = try decoder.decode(Account.self, from: data)
        XCTAssertEqual(decoded, property)
        XCTAssertEqual(decoded.realEstateDetails?.notes, "Long-term tenant")

        // Verify legacy Account JSON without `realEstateDetails` decodes cleanly
        let legacyJSON = """
        {
          "id": "11111111-1111-1111-1111-111111111111",
          "name": "Legacy Brokerage",
          "institution": "Schwab",
          "jurisdiction": "US",
          "nativeCurrency": "USD",
          "primaryCategory": "US_EQUITY",
          "liquidityTier": 1,
          "isLiquidForFIRE": true,
          "holdings": []
        }
        """.data(using: .utf8)!

        let legacyAccount = try decoder.decode(Account.self, from: legacyJSON)
        XCTAssertNil(legacyAccount.realEstateDetails)
        XCTAssertEqual(legacyAccount.name, "Legacy Brokerage")
    }
}
