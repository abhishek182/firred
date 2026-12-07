import Foundation
import FirredCore
#if canImport(MLXLMCommon) && canImport(MLXLLM)
import MLXLMCommon
import MLXLLM
#endif

/// On-device Gemma 2 + deterministic heuristic parser for savings/checking bank statements.
public final class GemmaBankStatementExtractorImpl: GemmaBankStatementExtractor, Sendable {
    private let contextBuilder = GemmaContextBuilder()
    private let jsonParser = GemmaBankStatementJSONParser()
    private let heuristicParser = BankStatementHeuristicParser()

    public init() {}

    public func extractBankStatement(
        from text: String,
        currency: CurrencyCode,
        knownSelfAccountHints: [String]
    ) async throws -> BankStatementExtractionResult {
        let trimmed = BankStatementHeuristicParser.excludingFixedAndTermDepositSections(from: text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return BankStatementExtractionResult()
        }

        #if canImport(MLXLMCommon) && canImport(MLXLLM)
        if await GemmaModelManager.shared.hasModelAvailable {
            do {
                let aiResult = try await extractWithMLX(
                    from: trimmed,
                    currency: currency,
                    knownSelfAccountHints: knownSelfAccountHints
                )
                if !aiResult.transactions.isEmpty || aiResult.closingBalanceNative != nil {
                    return aiResult
                }
            } catch {
                print("[Firred AI] Bank statement MLX fallback triggered: \(error.localizedDescription)")
            }
        }
        #endif

        return extractWithHeuristics(
            from: trimmed,
            currency: currency,
            knownSelfAccountHints: knownSelfAccountHints
        )
    }

    #if canImport(MLXLMCommon) && canImport(MLXLLM)
    private func extractWithMLX(
        from text: String,
        currency: CurrencyCode,
        knownSelfAccountHints: [String]
    ) async throws -> BankStatementExtractionResult {
        let chunks = chunkText(text, maxChars: 4500)
        var allTransactions: [ExtractedBankTransaction] = []
        var detectedInstitution = "Savings Bank"
        var openingBalance: Decimal? = nil
        var closingBalance: Decimal? = nil
        var statementMonth = Date()

        let container = try await GemmaModelManager.shared.getOrLoadModelContainer()

        for (idx, chunk) in chunks.enumerated() {
            let prompt = contextBuilder.buildBankStatementExtractionPrompt(
                rawText: chunk,
                currency: currency,
                knownSelfAccountHints: knownSelfAccountHints
            )

            let generatedText: String = try await container.perform { context in
                let userInput = UserInput(prompt: prompt)
                let input = try await context.processor.prepare(input: userInput)

                var parameters = GenerateParameters()
                parameters.temperature = 0.0
                parameters.maxTokens = 4096

                var fullText = ""
                _ = try MLXLMCommon.generate(input: input, parameters: parameters, context: context) { tokens in
                    let piece = context.tokenizer.decode(tokens: tokens)
                    fullText += piece
                    return .more
                }
                return fullText
            }

            if let parsed = jsonParser.parse(response: generatedText) {
                if idx == 0 {
                    detectedInstitution = parsed.institution
                    if let firstDate = parsed.transactions.first?.date {
                        statementMonth = firstDate
                    }
                }
                if openingBalance == nil || openingBalance == 0, let opening = parsed.openingBalanceNative {
                    openingBalance = opening
                }
                if let closing = parsed.closingBalanceNative, (closing > 0 || closingBalance == nil) {
                    closingBalance = closing
                }
                allTransactions.append(contentsOf: parsed.transactions)
            }
        }

        // Fill any missing balances via deterministic regex if Gemma omitted them
        let heuristic = extractWithHeuristics(from: text, currency: currency, knownSelfAccountHints: knownSelfAccountHints)
        let finalOpening = (openingBalance == nil || openingBalance == 0)
            ? (heuristic.openingBalanceNative ?? openingBalance)
            : openingBalance
        let finalClosing = (closingBalance == nil || closingBalance == 0)
            ? (heuristic.closingBalanceNative ?? closingBalance)
            : closingBalance

        return BankStatementExtractionResult(
            institution: detectedInstitution == "Savings Bank" ? heuristic.institution : detectedInstitution,
            openingBalanceNative: finalOpening,
            closingBalanceNative: finalClosing,
            statementMonth: allTransactions.first?.date ?? heuristic.statementMonth,
            transactions: allTransactions,
            usedOnDeviceAI: true
        )
    }

    private func chunkText(_ text: String, maxChars: Int) -> [String] {
        guard text.count > maxChars else { return [text] }
        let lines = text.components(separatedBy: .newlines)
        var chunks: [String] = []
        var current = ""
        for line in lines {
            if current.count + line.count + 1 > maxChars && !current.isEmpty {
                chunks.append(current)
                current = line
            } else {
                current += (current.isEmpty ? "" : "\n") + line
            }
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }
    #endif

    // MARK: - Deterministic Heuristic Fallback

    public func extractWithHeuristics(
        from text: String,
        currency: CurrencyCode,
        knownSelfAccountHints: [String]
    ) -> BankStatementExtractionResult {
        heuristicParser.parse(
            text: text,
            currency: currency,
            knownSelfAccountHints: knownSelfAccountHints
        )
    }
}
