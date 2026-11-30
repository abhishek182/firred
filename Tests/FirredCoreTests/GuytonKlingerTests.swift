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

    func testGuardrailRuleToggles() {
        let guardrails = GuytonKlingerGuardrails()
        let targetSWR = 3.25
        let upper = 3.90
        let lower = 2.60

        // Disabled capital preservation returns safeCorridor even above upper guardrail
        XCTAssertEqual(
            guardrails.evaluate(
                currentWithdrawalRate: 4.10,
                targetSWR: targetSWR,
                upperGuardrail: upper,
                lowerGuardrail: lower,
                isCapitalPreservationEnabled: false,
                isProsperityRuleEnabled: true
            ),
            .safeCorridor
        )

        // Disabled prosperity rule returns safeCorridor even below lower guardrail
        XCTAssertEqual(
            guardrails.evaluate(
                currentWithdrawalRate: 2.20,
                targetSWR: targetSWR,
                upperGuardrail: upper,
                lowerGuardrail: lower,
                isCapitalPreservationEnabled: true,
                isProsperityRuleEnabled: false
            ),
            .safeCorridor
        )
    }

    func testUserProfileLegacyDecodingDefaults() throws {
        let legacyJSON = """
        {
          "name": "Abhishek",
          "currentAge": 37,
          "lifeExpectancyAge": 95,
          "homeCountry": "IN",
          "baseCurrency": "INR",
          "targetSWRPercent": 3.25,
          "upperGuardrailPercent": 3.9,
          "lowerGuardrailPercent": 2.6,
          "cashCushionTargetMonths": 36,
          "homeCountryInflationPercent": 6.0,
          "monthlyBaselineExpenseNative": 150000,
          "activeJurisdictions": ["IN"],
          "hasCompletedOnboarding": true,
          "isGemmaAIEnabled": true,
          "gemmaModelVariant": "gemma-2-2b-it-4bit"
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(UserProfile.self, from: legacyJSON)
        XCTAssertTrue(decoded.isCapitalPreservationEnabled)
        XCTAssertEqual(decoded.capitalPreservationCutPercent, 10.0)
        XCTAssertTrue(decoded.isProsperityRuleEnabled)
        XCTAssertEqual(decoded.prosperityRaisePercent, 10.0)
        XCTAssertTrue(decoded.isInflationSkipEnabled)
        XCTAssertFalse(decoded.isPriorYearReturnNegative)
    }
}
