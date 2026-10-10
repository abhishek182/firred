import Foundation

/// Builds privacy-safe, anonymized context payloads for on-device Gemma AI inference.
public struct GemmaContextBuilder: Sendable {
    public init() {}

    /// Formats an anonymized decumulation prompt describing the portfolio state without exposing account numbers or sensitive credentials.
    public func buildDecumulationPrompt(
        userAge: Int,
        horizonYears: Int,
        baseCurrency: CurrencyCode,
        currentWithdrawalRate: Double,
        targetSWR: Double,
        runwayMonths: Double,
        guardrailStatus: GuardrailStatus,
        assetAllocationByCountry: [CountryJurisdiction: Double]
    ) -> String {
        var allocationText = ""
        for (country, pct) in assetAllocationByCountry {
            allocationText += "- \(country.displayName): \(String(format: "%.1f", pct))%\n"
        }

        return """
        <bos><start_of_turn>user
        You are a private, fiduciary financial intelligence assistant for early retirement (FIRE).
        The user retired early at age \(userAge) with a \(horizonYears)-year retirement horizon.
        Base Currency: \(baseCurrency.rawValue)

        Current Portfolio Metrics:
        - Current Annual Withdrawal Rate: \(String(format: "%.2f", currentWithdrawalRate))% (Target: \(String(format: "%.2f", targetSWR))%)
        - Guardrail Status: \(guardrailStatus.rawValue) (\(guardrailStatus.recommendation))
        - Cash Cushion Runway: \(String(format: "%.1f", runwayMonths)) months of essential expenses
        - Geographic Asset Distribution:
        \(allocationText)

        Task:
        1. Analyze if the user is spending or withdrawing at a sustainable rate.
        2. Provide 2-3 specific, actionable recommendations on withdrawal sequencing and risk mitigation.
        3. Maintain a calm, analytical tone focused on multi-decade capital preservation.
        <end_of_turn>
        <start_of_turn>model
        """
    }
}
