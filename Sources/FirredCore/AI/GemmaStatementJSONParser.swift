import Foundation

/// Decodes structured financial data from raw on-device Gemma AI responses.
public struct GemmaStatementJSONParser: Sendable {
    public init() {}

    private struct JSONAccountPayload: Codable {
        let accountName: String?
        let institution: String?
        let confidence: Double?
        let holdings: [JSONHoldingPayload]?
    }

    private struct JSONHoldingPayload: Codable {
        let symbol: String?
        let name: String?
        let quantity: Double?
        let value: Double?
        let currency: String?
        let suggestedCategory: String?
        let confidence: Double?
        let sourceRow: String?
    }

    /// Parses the raw string response from Gemma into typed GemmaExtractedAccount models.
    public func parse(
        response: String,
        activeCurrencies: [CurrencyCode] = [.inr, .usd],
        fallbackJurisdiction: CountryJurisdiction = .india
    ) -> [GemmaExtractedAccount] {
        guard let jsonString = extractJSONSubstring(from: response) else {
            return []
        }

        guard let data = jsonString.data(using: .utf8) else {
            return []
        }

        let decoder = JSONDecoder()

        // 1. Try decoding as a single account object
        if let singleAccount = try? decoder.decode(JSONAccountPayload.self, from: data) {
            if let acc = convertToAccount(singleAccount, activeCurrencies: activeCurrencies, fallbackJurisdiction: fallbackJurisdiction) {
                return [acc]
            }
        }

        // 2. Try decoding as an array of account objects
        if let accountList = try? decoder.decode([JSONAccountPayload].self, from: data) {
            let accounts = accountList.compactMap {
                convertToAccount($0, activeCurrencies: activeCurrencies, fallbackJurisdiction: fallbackJurisdiction)
            }
            if !accounts.isEmpty {
                return accounts
            }
        }

        return []
    }

    /// Strips markdown fences (```json ... ```) or extracts JSON object substring between { and },
    /// then removes `//` comment lines and trailing commas that small models emit.
    public func extractJSONSubstring(from text: String) -> String? {
        rawJSONSubstring(from: text).map(Self.sanitizeLooseJSON)
    }

    static func sanitizeLooseJSON(_ json: String) -> String {
        let withoutComments = json
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        return withoutComments.replacingOccurrences(
            of: #",(\s*[}\]])"#,
            with: "$1",
            options: .regularExpression
        )
    }

    private func rawJSONSubstring(from text: String) -> String? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Handle ```json ... ``` code blocks
        if let startFence = cleaned.range(of: "```json") {
            let afterFence = cleaned[startFence.upperBound...]
            if let endFence = afterFence.range(of: "```") {
                return String(afterFence[..<endFence.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                return String(afterFence).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } else if let startFence = cleaned.range(of: "```") {
            let afterFence = cleaned[startFence.upperBound...]
            if let endFence = afterFence.range(of: "```") {
                return String(afterFence[..<endFence.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Search for outer { ... } or [ ... ], respecting whichever opens first
        let firstBrace = cleaned.firstIndex(of: "{")
        let firstBracket = cleaned.firstIndex(of: "[")

        if let bracket = firstBracket, let brace = firstBrace {
            if bracket < brace {
                if let lastBracket = cleaned.lastIndex(of: "]"), bracket < lastBracket {
                    return String(cleaned[bracket...lastBracket])
                }
            } else {
                if let lastBrace = cleaned.lastIndex(of: "}"), brace < lastBrace {
                    return String(cleaned[brace...lastBrace])
                }
            }
        } else if let bracket = firstBracket, let lastBracket = cleaned.lastIndex(of: "]"), bracket < lastBracket {
            return String(cleaned[bracket...lastBracket])
        } else if let brace = firstBrace, let lastBrace = cleaned.lastIndex(of: "}"), brace < lastBrace {
            return String(cleaned[brace...lastBrace])
        }

        return nil
    }

    private func convertToAccount(
        _ payload: JSONAccountPayload,
        activeCurrencies: [CurrencyCode],
        fallbackJurisdiction: CountryJurisdiction
    ) -> GemmaExtractedAccount? {
        let accountName = payload.accountName ?? "AI-Extracted Portfolio"
        let institution = payload.institution ?? "Imported Broker"
        let accountConfidence = min(max(payload.confidence ?? 0.85, 0.0), 1.0)

        var holdings: [GemmaExtractedHolding] = []
        let rawHoldings = payload.holdings ?? []

        for rawHolding in rawHoldings {
            guard let symbol = rawHolding.symbol, !symbol.isEmpty else { continue }
            let name = rawHolding.name ?? symbol

            let qtyVal = rawHolding.quantity ?? 1.0
            let quantity = Decimal(qtyVal)

            let valVal = rawHolding.value ?? 0.0
            let value = Decimal(valVal)

            // Resolve Currency
            let rawCurr = (rawHolding.currency ?? "").uppercased()
            let matchedCurrency = CurrencyCode(rawValue: rawCurr) ?? (activeCurrencies.first ?? .inr)

            // Resolve Category
            let rawCat = (rawHolding.suggestedCategory ?? "").uppercased()
            let category = resolveCategory(rawCategory: rawCat, matchedCurrency: matchedCurrency)

            let holdingConfidence = min(max(rawHolding.confidence ?? 0.80, 0.0), 1.0)
            let sourceRow = rawHolding.sourceRow ?? "\(symbol) \(name) \(valVal)"

            holdings.append(GemmaExtractedHolding(
                symbol: symbol,
                name: name,
                quantity: quantity,
                value: value,
                currency: matchedCurrency,
                suggestedCategory: category,
                confidence: holdingConfidence,
                sourceRow: sourceRow
            ))
        }

        guard !holdings.isEmpty else { return nil }

        let jurisdiction: CountryJurisdiction
        if let firstHolding = holdings.first {
            jurisdiction = firstHolding.suggestedCategory.defaultJurisdiction
        } else {
            jurisdiction = fallbackJurisdiction
        }

        return GemmaExtractedAccount(
            accountName: accountName,
            institution: institution,
            jurisdiction: jurisdiction,
            nativeCurrency: holdings.first?.currency ?? .inr,
            confidence: accountConfidence,
            holdings: holdings
        )
    }

    private func resolveCategory(rawCategory: String, matchedCurrency: CurrencyCode) -> InstrumentCategory {
        // Direct matching by rawValue enum string
        if let direct = InstrumentCategory(rawValue: rawCategory) {
            return direct
        }

        // Fuzzy matches for common model variants
        let lower = rawCategory.lowercased()
        if lower.contains("us_equity") || lower.contains("us stock") || lower.contains("us_stock") {
            return .usStockOrETF
        }
        if lower.contains("401k") { return .us401k }
        if lower.contains("roth") { return .usRothIRA }
        if lower.contains("trad") && lower.contains("ira") { return .usTraditionalIRA }
        if lower.contains("tbill") || lower.contains("treasury") { return .usTreasuryBill }
        if lower.contains("mf") || lower.contains("mutual") { return .inMutualFundDirect }
        if lower.contains("equity") || lower.contains("stock") {
            return matchedCurrency == .inr ? .inDirectEquity : .usStockOrETF
        }
        if lower.contains("ppf") { return .inPPF }
        if lower.contains("epf") || lower.contains("vpf") { return .inEPF }
        if lower.contains("nps") { return .inNPS }
        if lower.contains("sgb") || lower.contains("gold") { return .inSGB }
        if lower.contains("fd") || lower.contains("fixed deposit") { return .inFixedDeposit }
        if lower.contains("cash") || lower.contains("saving") || lower.contains("money_market") { return .cashSavings }
        if lower.contains("ucits") { return .ucitsETF }

        return .other
    }
}
