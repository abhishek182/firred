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

    func testSummarizeGroupsSortsAndTotals() {
        func acct(_ name: String, _ category: InstrumentCategory, _ balance: Decimal, _ currency: CurrencyCode = .inr) -> Account {
            Account(name: name, institution: "", jurisdiction: .india, nativeCurrency: currency,
                    primaryCategory: category, liquidityTier: .instant, manualBalanceNative: balance)
        }
        let accounts = [
            acct("PPF", .inPPF, 300),
            acct("Small savings", .cashSavings, 100),
            acct("Big savings", .cashSavings, 500),
            acct("USD cash", .cashSavings, 10, .usd),
        ]
        // 1 USD = 80 INR for this test
        let summaries = AssetGroupSummary.summarize(accounts) { account in
            account.nativeCurrency == .usd ? account.totalBalanceNative * 80 : account.totalBalanceNative
        }

        XCTAssertEqual(summaries.map(\.group), [.cash, .retirement])
        XCTAssertEqual(summaries[0].accounts.map(\.name), ["USD cash", "Big savings", "Small savings"])
        XCTAssertEqual(summaries[0].totalBase, 1400)
        XCTAssertEqual(summaries[1].totalBase, 300)
        XCTAssertTrue(AssetGroupSummary.summarize([], valueInBase: { _ in 0 }).isEmpty)
    }
}
