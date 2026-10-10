import XCTest
@testable import FirredCore

final class SWRCalculatorTests: XCTestCase {
    func testCurrentWithdrawalRateCalculation() {
        let calculator = SWRCalculator()
        // Spending 32,500 on 1,000,000 net worth = 3.25%
        let spending = Decimal(32500)
        let netWorth = Decimal(1000000)

        let rate = calculator.calculateCurrentWithdrawalRate(
            annualizedSpending: spending,
            totalLiquidNetWorth: netWorth
        )

        XCTAssertEqual(rate, 3.25, accuracy: 0.001)
    }

    func testSafeSpendingLimitCalculation() {
        let calculator = SWRCalculator()
        let netWorth = Decimal(2000000)
        let targetSWR = 3.5 // 3.5%

        let limit = calculator.calculateSafeSpendingLimit(
            targetSWRPercent: targetSWR,
            totalLiquidNetWorth: netWorth
        )

        XCTAssertEqual(limit, Decimal(70000))
    }
}
