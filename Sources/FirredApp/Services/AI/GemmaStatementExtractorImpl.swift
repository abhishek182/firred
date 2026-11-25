import Foundation
import FirredCore
#if canImport(MLXLMCommon) && canImport(MLXLLM)
import MLXLMCommon
import MLXLLM
#endif

/// Implementation of GemmaStatementExtractor for on-device statement parsing and instrument classification.
/// Executes embedded Gemma 2 on Apple Silicon via MLX when model weights are available,
/// with automatic graceful fallback to deterministic pattern-matching heuristics.
public final class GemmaStatementExtractorImpl: GemmaStatementExtractor, Sendable {
    private let contextBuilder = GemmaContextBuilder()
    private let jsonParser = GemmaStatementJSONParser()

    public init() {}

    /// Extracts and categorizes accounts and holdings from unstructured statement text.
    public func extractAccounts(
        from text: String,
        currencies: [CurrencyCode]
    ) async throws -> [GemmaExtractedAccount] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        #if canImport(MLXLMCommon) && canImport(MLXLLM)
        if await GemmaModelManager.shared.hasModelAvailable {
            do {
                let aiAccounts = try await extractWithMLX(from: trimmed, currencies: currencies)
                if !aiAccounts.isEmpty {
                    return aiAccounts
                }
            } catch {
                // If on-device inference encounters an error, proceed to heuristic extractor
                print("[Firred AI] MLX inference fallback triggered: \(error.localizedDescription)")
            }
        }
        #endif

        return extractWithHeuristics(from: trimmed, currencies: currencies)
    }

    #if canImport(MLXLMCommon) && canImport(MLXLLM)
    // MARK: - MLX On-Device Inference Engine

    private func extractWithMLX(
        from text: String,
        currencies: [CurrencyCode]
    ) async throws -> [GemmaExtractedAccount] {
        let prompt = contextBuilder.buildStatementExtractionPrompt(rawText: text, activeCurrencies: currencies)
        let container = try await GemmaModelManager.shared.getOrLoadModelContainer()

        let generatedText: String = try await container.perform { context in
            let userInput = UserInput(prompt: prompt)
            let input = try await context.processor.prepare(input: userInput)

            var parameters = GenerateParameters()
            parameters.temperature = 0.0 // Greedy deterministic generation for financial figures
            parameters.maxTokens = 2048

            var fullText = ""
            _ = try MLXLMCommon.generate(input: input, parameters: parameters, context: context) { tokens in
                let chunk = context.tokenizer.decode(tokens: tokens)
                fullText += chunk
                return .more
            }
            return fullText
        }

        let fallbackJurisdiction: CountryJurisdiction = currencies.first == .inr ? .india : .unitedStates
        return jsonParser.parse(
            response: generatedText,
            activeCurrencies: currencies,
            fallbackJurisdiction: fallbackJurisdiction
        )
    }
    #endif

    // MARK: - Deterministic Pattern Matching & Heuristic Fallback

    private func extractWithHeuristics(
        from text: String,
        currencies: [CurrencyCode]
    ) -> [GemmaExtractedAccount] {
        let defaultCurrency = currencies.first ?? .inr

        // Split lines and parse tabular or colon-delimited records
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }

        guard !lines.isEmpty else {
            return []
        }

        var extractedHoldings: [GemmaExtractedHolding] = []
        var detectedAccountTotal: Decimal? = nil
        var institutionName = "Imported Broker"
        var accountName = "AI-Extracted Portfolio"

        // Sniff potential institution names from header lines
        for line in lines.prefix(10) {
            let lower = line.lowercased()
            if lower.contains("zerodha") {
                institutionName = "Zerodha Broking"
                accountName = "Zerodha Equity"
            } else if lower.contains("schwab") {
                institutionName = "Charles Schwab"
                accountName = "Schwab Brokerage"
            } else if lower.contains("fidelity") {
                institutionName = "Fidelity Investments"
                accountName = "Fidelity Account"
            } else if lower.contains("vanguard") {
                institutionName = "Vanguard Group"
                accountName = "Vanguard Brokerage"
            } else if lower.contains("cams") || lower.contains("kfintech") {
                institutionName = "CAMS / KFintech"
                accountName = "Mutual Fund Folios"
            } else if lower.contains("hdfc") {
                institutionName = "HDFC Bank"
            } else if lower.contains("icici") {
                institutionName = "ICICI Direct"
            }
        }

        for line in lines {
            let lower = line.lowercased()

            // Check for statement total safeguards
            if lower.contains("total portfolio") || lower.contains("total value") || lower.contains("account value") || lower.contains("net worth") {
                if let val = extractTrailingNumber(from: line) {
                    detectedAccountTotal = val
                }
                continue
            }

            // Skip headers or disclaimers
            if lower.contains("disclaimer") || lower.contains("page ") || lower.contains("generated on") || lower.contains("statement period") {
                continue
            }

            // Try delimiter patterns (comma, tab, pipe, multi-space)
            let columns = splitColumns(line)
            guard columns.count >= 2 else { continue }

            if let holding = parseHoldingRow(columns: columns, rawLine: line, activeCurrencies: currencies, defaultCurrency: defaultCurrency) {
                extractedHoldings.append(holding)
            }
        }

        guard !extractedHoldings.isEmpty else {
            return []
        }

        // Safeguard: Cross-check extracted holdings sum against detected total
        var accountConfidence = 0.90
        if let total = detectedAccountTotal, total > 0 {
            let holdingsSum = extractedHoldings.reduce(Decimal.zero) { $0 + $1.value }
            let diff = abs(NSDecimalNumber(decimal: holdingsSum - total).doubleValue)
            let totalDbl = NSDecimalNumber(decimal: total).doubleValue
            let ratio = diff / totalDbl
            if ratio > 0.05 {
                // If sum diverges more than 5%, lower confidence
                accountConfidence = max(0.50, 0.90 - ratio)
            }
        }

        let jurisdiction: CountryJurisdiction = defaultCurrency == .inr ? .india : .unitedStates

        let account = GemmaExtractedAccount(
            accountName: accountName,
            institution: institutionName,
            jurisdiction: jurisdiction,
            nativeCurrency: defaultCurrency,
            confidence: accountConfidence,
            holdings: extractedHoldings
        )

        return [account]
    }

    // MARK: - Row Parsing & Inference Helpers

    private func parseHoldingRow(
        columns: [String],
        rawLine: String,
        activeCurrencies: [CurrencyCode],
        defaultCurrency: CurrencyCode
    ) -> GemmaExtractedHolding? {
        // Collect numeric candidate columns
        var numbers: [(val: Decimal, idx: Int)] = []
        var textCols: [(text: String, idx: Int)] = []

        for (idx, col) in columns.enumerated() {
            let clean = col.replacingOccurrences(of: ",", with: "")
                .replacingOccurrences(of: "₹", with: "")
                .replacingOccurrences(of: "$", with: "")
                .replacingOccurrences(of: "£", with: "")
                .replacingOccurrences(of: "€", with: "")
                .trimmingCharacters(in: .whitespaces)

            if let num = Decimal(string: clean), num > 0 {
                numbers.append((num, idx))
            } else if !col.trimmingCharacters(in: .whitespaces).isEmpty {
                textCols.append((col.trimmingCharacters(in: .whitespaces), idx))
            }
        }

        guard !textCols.isEmpty, !numbers.isEmpty else { return nil }

        // First non-numeric column is the symbol or identifier
        let symbolCandidate = textCols[0].text
        // Ignore column headers if accidentally parsed
        let lowerSym = symbolCandidate.lowercased()
        if lowerSym == "symbol" || lowerSym == "ticker" || lowerSym == "instrument" || lowerSym == "name" || lowerSym == "description" {
            return nil
        }

        let nameCandidate = textCols.count > 1 ? textCols[1].text : symbolCandidate

        // Quantities are typically smaller than market values
        let quantity: Decimal
        let value: Decimal

        if numbers.count >= 2 {
            let sorted = numbers.map(\.val).sorted()
            quantity = sorted[0]
            value = sorted[sorted.count - 1]
        } else {
            value = numbers[0].val
            quantity = 1.0
        }

        // Classify Category & Currency
        let (category, confidence, currency) = classifyInstrument(
            symbol: symbolCandidate,
            name: nameCandidate,
            rawRow: rawLine,
            activeCurrencies: activeCurrencies,
            defaultCurrency: defaultCurrency
        )

        return GemmaExtractedHolding(
            symbol: symbolCandidate,
            name: nameCandidate,
            quantity: quantity,
            value: value,
            currency: currency,
            suggestedCategory: category,
            confidence: confidence,
            sourceRow: rawLine
        )
    }

    private func classifyInstrument(
        symbol: String,
        name: String,
        rawRow: String,
        activeCurrencies: [CurrencyCode],
        defaultCurrency: CurrencyCode
    ) -> (InstrumentCategory, Double, CurrencyCode) {
        let combined = "\(symbol) \(name) \(rawRow)".lowercased()

        // 1. Check Currency explicitly
        var matchedCurrency = defaultCurrency
        for curr in activeCurrencies {
            if combined.contains(curr.rawValue.lowercased()) || combined.contains(curr.symbol.lowercased()) {
                matchedCurrency = curr
                break
            }
        }

        // 2. High confidence instrument signatures (>= 0.85)
        if combined.contains("vti") || combined.contains("voo") || combined.contains("qqq") || combined.contains("spy") || combined.contains("nyse") || combined.contains("nasdaq") {
            return (.usStockOrETF, 0.95, .usd)
        }
        if combined.contains("401k") || combined.contains("401(k)") {
            return (.us401k, 0.95, .usd)
        }
        if combined.contains("roth ira") {
            return (.usRothIRA, 0.95, .usd)
        }
        if combined.contains("traditional ira") || combined.contains("trad ira") {
            return (.usTraditionalIRA, 0.95, .usd)
        }
        if combined.contains("t-bill") || combined.contains("treasury bill") {
            return (.usTreasuryBill, 0.92, .usd)
        }
        if combined.contains("vwra") || combined.contains("cspx") || combined.contains("ucits") {
            return (.ucitsETF, 0.92, matchedCurrency == .gbp ? .gbp : .usd)
        }
        if combined.contains("ppf") || combined.contains("public provident") {
            return (.inPPF, 0.95, .inr)
        }
        if combined.contains("epf") || combined.contains("provident fund") {
            return (.inEPF, 0.92, .inr)
        }
        if combined.contains("nps") || combined.contains("pran") || combined.contains("national pension") {
            return (.inNPS, 0.92, .inr)
        }
        if combined.contains("sgb") || combined.contains("sovereign gold") {
            return (.inSGB, 0.92, .inr)
        }
        if combined.contains("liquid fund") || combined.contains("direct-growth") || combined.contains("direct plan") || combined.contains("amfi") || symbol.count == 6 {
            return (.inMutualFundDirect, 0.90, .inr)
        }
        if combined.contains("savings") || combined.contains("checking") || combined.contains("bank balance") || combined.contains("cash") {
            return (.cashSavings, 0.88, matchedCurrency)
        }

        // 3. Medium confidence signatures (0.40 - 0.65)
        if combined.contains("equity") || combined.contains("ltd") || combined.contains("limited") || combined.contains("inc") || combined.contains("corp") {
            let cat: InstrumentCategory = matchedCurrency == .inr ? .inDirectEquity : .usStockOrETF
            return (cat, 0.55, matchedCurrency)
        }
        if combined.contains("mutual fund") || combined.contains("growth") {
            let cat: InstrumentCategory = matchedCurrency == .inr ? .inMutualFundDirect : .other
            return (cat, 0.60, matchedCurrency)
        }

        // 4. Low confidence / ambiguous (< 0.30)
        return (.other, 0.25, matchedCurrency)
    }

    private func splitColumns(_ line: String) -> [String] {
        if line.contains(",") {
            return line.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        if line.contains("\t") {
            return line.components(separatedBy: "\t").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        if line.contains("|") {
            return line.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        // Split by 2 or more spaces
        let regex = try? NSRegularExpression(pattern: "\\s{2,}")
        let range = NSRange(location: 0, length: line.utf16.count)
        if let regex = regex {
            let modified = regex.stringByReplacingMatches(in: line, options: [], range: range, withTemplate: "||")
            return modified.components(separatedBy: "||").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        return [line]
    }

    private func extractTrailingNumber(from line: String) -> Decimal? {
        let tokens = line.components(separatedBy: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ":,₹$£€")))
            .filter { !$0.isEmpty }
        for token in tokens.reversed() {
            if let num = Decimal(string: token), num > 0 {
                return num
            }
        }
        return nil
    }
}
