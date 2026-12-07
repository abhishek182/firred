import XCTest
@testable import FirredCore

final class AssetGroupTests: XCTestCase {
    func testEveryInstrumentCategoryMapsToAGroup() {
        let expected: [InstrumentCategory: AssetGroup] = [
            .cashSavings: .cash,
            .inMutualFundDirect: .mutualFunds,
            .usStockOrETF: .stocksAndETFs, .inDirectEquity: .stocksAndETFs, .ucitsETF: .stocksAndETFs,
            .us401k: .retirement, .usTraditionalIRA: .retirement, .usRothIRA: .retirement,
            .inPPF: .retirement, .inEPF: .retirement, .inNPS: .retirement,
            .usTreasuryBill: .fixedIncome, .inFixedDeposit: .fixedIncome,
            .realEstate: .realEstate,
            .inSGB: .goldAndOthers, .preciousMetals: .goldAndOthers, .crypto: .goldAndOthers, .other: .goldAndOthers,
        ]
        XCTAssertEqual(Set(expected.keys), Set(InstrumentCategory.allCases), "Update the mapping test when categories change")
        for (category, group) in expected {
            XCTAssertEqual(AssetGroup(category: category), group, "\(category)")
        }
    }

    func testGroupsSortMostLiquidFirst() {
        XCTAssertEqual(AssetGroup.allCases.sorted().first, .cash)
        XCTAssertEqual(AssetGroup.allCases.sorted().last, .realEstate)
        XCTAssertEqual(Set(AssetGroup.allCases.map(\.sortOrder)).count, AssetGroup.allCases.count)
    }

    func testAccountExposesGroup() {
        let account = Account(
            name: "PPF", institution: "SBI", jurisdiction: .india, nativeCurrency: .inr,
            primaryCategory: .inPPF, liquidityTier: .locked
        )
        XCTAssertEqual(account.assetGroup, .retirement)
        XCTAssertEqual(account.liquidityTier.availabilityLabel, "Locked")
    }
}
