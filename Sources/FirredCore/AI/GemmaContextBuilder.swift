import Foundation

/// Builds privacy-safe, anonymized context payloads for on-device Gemma AI inference.
/// Prompts are plain user-turn text: the tokenizer's chat template adds Gemma's turn markers.
public struct GemmaContextBuilder: Sendable {
    public init() {}

    static let jsonOnlyInstruction = """
    Respond with exactly one JSON object that follows the schema, including every row of the statement. \
    Do not add explanations, markdown fences, code, or comments.
    """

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

        Output JSON shape (placeholders in <angle brackets>; replace every one with values read from the statement, never copy them):
        {
          "accountName": <text>,
          "institution": <text>,
          "confidence": <0.0 to 1.0>,
          "holdings": [
            {
              "symbol": <text>,
              "name": <text>,
              "quantity": <number>,
              "value": <number>,
              "currency": <currency code>,
              "suggestedCategory": <one category value>,
              "confidence": <0.0 to 1.0>,
              "sourceRow": <exact matching text row>
            }
          ]
        }

        Statement Content:
        \(truncated)

        \(Self.jsonOnlyInstruction)
        """
    }

    /// Formats a bank statement cashflow extraction prompt for on-device Gemma.
    public func buildBankStatementExtractionPrompt(
        rawText: String,
        currency: CurrencyCode,
        knownSelfAccountHints: [String] = []
    ) -> String {
        let maxChars = 6000
        let truncated = rawText.count > maxChars ? String(rawText.prefix(maxChars)) + "\n...[truncated]" : rawText
        let hintsText = knownSelfAccountHints.isEmpty ? "None provided" : knownSelfAccountHints.joined(separator: ", ")

        return """
        You are an on-device, air-gapped financial parser analyzing a savings/checking bank statement.
        Extract openingBalance, closingBalance, and each transaction into strict JSON.

        Rules:
        1. COPY ALL NUMBERS (balances, amounts) VERBATIM. Never invent or estimate amounts.
        2. Set "openingBalance" and "closingBalance" ONLY if explicitly stated in this text excerpt; otherwise set them to null (never use 0 or guess).
        3. Currency is \(currency.rawValue).
        4. Known user self-accounts (transfers to/from these are self-transfers, NOT spending): [\(hintsText)].
        5. Set "direction" to "DEBIT" or "CREDIT".
        6. Set "channel" to one of: UPI, CC_BILL, NEFT_IMPS, DEBIT_CARD, ACH_WIRE, INTEREST, OTHER.
        7. Set "category" to one of:
           - CREDIT_CARD_BILL (payments to CRED, BillDesk, HDFC/ICICI/SBI/Amex/Axis Card)
           - UPI_EVERYDAY (small-ticket UPI merchant/person payments)
           - HOUSING_UTILITIES (rent, electricity, water, internet, broadband, gas)
           - FOOD_DINING (Swiggy, Zomato, restaurants, groceries, BigBasket, Blinkit)
           - TRAVEL_LEISURE (flights, hotels, Uber, Ola, IRCTC, entertainment)
           - HEALTH_MEDICAL (pharmacy, hospital, doctor, insurance)
           - SHOPPING (Amazon, Flipkart, retail)
           - ONE_OFF_CAPITAL (large vehicle/renovation/appliances)
           - SELF_TRANSFER (transfers between the user's own savings accounts)
           - INVESTMENT_TRANSFER (Zerodha, Groww, CAMS, Kuvera, INDmoney, PPF, NPS, MF SIP, Fixed Deposit, Term Deposit)
           - INCOME_INFLOW (interest, dividends, refunds, credits)
           - OTHER_SPEND (other true expenses)
        8. Set "isSelfTransfer": true if the transaction is a transfer between the user's own accounts.

        Output JSON shape (placeholders in <angle brackets>; replace every one with values read from the statement, never copy them):
        {
          "institution": <bank name as text>,
          "openingBalance": <number or null>,
          "closingBalance": <number or null>,
          "transactions": [
            {
              "date": <"YYYY-MM-DD">,
              "narration": <row description as text>,
              "merchant": <payee or payer as text>,
              "amount": <positive number>,
              "direction": <"DEBIT" or "CREDIT">,
              "channel": <one channel value>,
              "category": <one category value>,
              "isSelfTransfer": <true or false>
            }
          ]
        }

        Statement Text:
        \(truncated)

        \(Self.jsonOnlyInstruction)
        """
    }
}
