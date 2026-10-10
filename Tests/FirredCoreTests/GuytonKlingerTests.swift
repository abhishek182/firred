import XCTest
@testable import FirredCore

final class GuytonKlingerTests: XCTestCase {
    func testGuardrailEvaluation() {
        let guardrails = GuytonKlingerGuardrails()
        let targetSWR = 3.25
        let upper = 3.90
        let lower = 2.60

        // Test safe corridor
        XCTAssertEqual(
            guardrails.evaluate(currentWithdrawalRate: 3.30, targetSWR: targetSWR, upperGuardrail: upper, lowerGuardrail: lower),
            .safeCorridor
        )

        // Test prosperity allowed
        XCTAssertEqual(
            guardrails.evaluate(currentWithdrawalRate: 2.40, targetSWR: targetSWR, upperGuardrail: upper, lowerGuardrail: lower),
            .prosperityAllowed
        )

        // Test caution (halfway to upper)
        XCTAssertEqual(
            guardrails.evaluate(currentWithdrawalRate: 3.75, targetSWR: targetSWR, upperGuardrail: upper, lowerGuardrail: lower),
            .caution
        )

        // Test capital preservation breached
        XCTAssertEqual(
            guardrails.evaluate(currentWithdrawalRate: 4.10, targetSWR: targetSWR, upperGuardrail: upper, lowerGuardrail: lower),
            .capitalPreservationTriggered
        )
    }
}
