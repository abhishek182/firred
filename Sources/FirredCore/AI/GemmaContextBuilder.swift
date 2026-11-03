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

    /// Formats a statement extraction prompt instructing on-device Gemma to extract accounts and holdings as structured JSON.
    /// Instructions enforce copying numbers verbatim and lowering confidence when column mapping or category is ambiguous.
    public func buildStatementExtractionPrompt(
        rawText: String,
        activeCurrencies: [CurrencyCode]
    ) -> String {
        let maxChars = 6000
        let truncated = rawText.count > maxChars ? String(rawText.prefix(maxChars)) + "\n...[truncated]" : rawText
        let currencyList = activeCurrencies.map { $0.rawValue }.joined(separator: ", ")

        return """
        <bos><start_of_turn>user
        You are an on-device, air-gapped financial parser and categorizer for early retirees.
        Analyze the following statement or ledger export text and extract account holdings into a strict JSON format.

        Rules:
        1. COPY ALL NUMBERS (quantity, price, market value) VERBATIM from the text. Never guess, invent, or estimate numbers.
        2. Assign a confidence score from 0.0 to 1.0 for each holding. Lower the confidence score (< 0.70) if column alignment or category is ambiguous.
        3. Only use active currencies where possible: [\(currencyList)].
        4. Categorize each holding into one of the following:
           - US_EQUITY (US Stocks, ETFs)
           - US_401K (401k / 403b)
           - US_ROTH_IRA (Roth IRA)
           - US_TRAD_IRA (Traditional IRA)
           - US_TBILL (US Treasury Bills)
           - IN_MF_DIRECT (Indian Direct Mutual Funds)
           - IN_EQUITY (Indian Direct Equities / Stocks)
           - IN_PPF (Public Provident Fund)
           - IN_EPF (Employees Provident Fund)
           - IN_NPS (National Pension System)
           - IN_SGB (Sovereign Gold Bonds)
           - IN_FD (Fixed Deposits)
           - CASH (Checking, Savings, Liquid cash)
           - UCITS_ETF (Global / Irish UCITS ETFs)
           - OTHER (Uncertain / unclassified)

        Output JSON schema:
        {
          "accountName": "string",
          "institution": "string",
          "confidence": 0.95,
          "holdings": [
            {
              "symbol": "string",
              "name": "string",
              "quantity": 100.0,
              "value": 15000.0,
              "currency": "USD",
              "suggestedCategory": "US_EQUITY",
              "confidence": 0.90,
              "sourceRow": "exact matching text row"
            }
          ]
        }

        Statement Content:
        \(truncated)
        <end_of_turn>
        <start_of_turn>model
        """
    }
}
