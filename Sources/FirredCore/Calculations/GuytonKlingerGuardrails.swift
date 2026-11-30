import Foundation

/// Status of the portfolio withdrawal rate against Guyton-Klinger boundaries.
public enum GuardrailStatus: String, Sendable, Codable {
    /// Withdrawal rate is below the prosperity boundary (safe to expand spending).
    case prosperityAllowed = "PROSPERITY"
    /// Nominal safe corridor within target bounds.
    case safeCorridor = "SAFE"
    /// Approaching upper guardrail (monitor closely).
    case caution = "CAUTION"
    /// Upper guardrail breached: capital preservation rule triggers spending reduction.
    case capitalPreservationTriggered = "CAPITAL_PRESERVATION"

    public var recommendation: String {
        switch self {
        case .prosperityAllowed:
            return "Withdrawal rate is comfortably low. You have room for discretionary spending increases."
        case .safeCorridor:
            return "Spending is aligned with your long-term plan. Stay the course."
        case .caution:
            return "Withdrawal rate is nearing the upper guardrail. Monitor discretionary burn rate."
        case .capitalPreservationTriggered:
            return "Capital Preservation Guardrail triggered. Recommend trimming discretionary expenses by 10% to protect portfolio longevity."
        }
    }
}

/// Evaluates dynamic Guyton-Klinger capital preservation and prosperity guardrails.
public struct GuytonKlingerGuardrails: Sendable {
    public init() {}

    /// Evaluates current withdrawal rate against user-configured guardrails.
    public func evaluate(
        currentWithdrawalRate: Double,
        targetSWR: Double,
        upperGuardrail: Double,
        lowerGuardrail: Double,
        isCapitalPreservationEnabled: Bool = true,
        isProsperityRuleEnabled: Bool = true
    ) -> GuardrailStatus {
        if isCapitalPreservationEnabled && currentWithdrawalRate >= upperGuardrail {
            return .capitalPreservationTriggered
        } else if isCapitalPreservationEnabled && currentWithdrawalRate >= (targetSWR + (upperGuardrail - targetSWR) * 0.5) {
            return .caution
        } else if isProsperityRuleEnabled && currentWithdrawalRate <= lowerGuardrail {
            return .prosperityAllowed
        } else {
            return .safeCorridor
        }
    }
}
