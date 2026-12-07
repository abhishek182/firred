import Foundation

/// A single transaction extracted from a savings/checking bank statement before persistence.
public struct ExtractedBankTransaction: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var date: Date
    public var narration: String
    public var merchantOrCounterparty: String
    public var amountNative: Decimal
    public var direction: TransactionDirection
    public var channel: PaymentChannel
    public var spendCategory: SpendCategory
    public var isExcludedFromSpend: Bool

    public init(
        id: UUID = UUID(),
        date: Date,
        narration: String,
        merchantOrCounterparty: String = "",
        amountNative: Decimal,
        direction: TransactionDirection,
        channel: PaymentChannel,
        spendCategory: SpendCategory,
        isExcludedFromSpend: Bool? = nil
    ) {
        self.id = id
        self.date = date
        self.narration = narration
        self.merchantOrCounterparty = merchantOrCounterparty.isEmpty ? narration : merchantOrCounterparty
        self.amountNative = amountNative
        self.direction = direction
        self.channel = channel
        self.spendCategory = spendCategory
        self.isExcludedFromSpend = isExcludedFromSpend ?? (direction == .credit || spendCategory.isDefaultExcludedFromSpend)
    }
}

/// Structured output of parsing a monthly savings/checking bank statement.
public struct BankStatementExtractionResult: Sendable, Equatable {
    public var institution: String
    public var openingBalanceNative: Decimal?
    public var closingBalanceNative: Decimal?
    public var statementMonth: Date
    public var transactions: [ExtractedBankTransaction]
    public var usedOnDeviceAI: Bool
    /// Totals printed in the statement's own summary, kept only when they tie out with the balances.
    public var statementDebitTotalNative: Decimal?
    public var statementCreditTotalNative: Decimal?

    public init(
        institution: String = "Savings Bank",
        openingBalanceNative: Decimal? = nil,
        closingBalanceNative: Decimal? = nil,
        statementMonth: Date = Date(),
        transactions: [ExtractedBankTransaction] = [],
        usedOnDeviceAI: Bool = false,
        statementDebitTotalNative: Decimal? = nil,
        statementCreditTotalNative: Decimal? = nil
    ) {
        self.institution = institution
        self.openingBalanceNative = openingBalanceNative
        self.closingBalanceNative = closingBalanceNative
        self.statementMonth = statementMonth
        self.transactions = transactions
        self.usedOnDeviceAI = usedOnDeviceAI
        self.statementDebitTotalNative = statementDebitTotalNative
        self.statementCreditTotalNative = statementCreditTotalNative
    }
}

extension BankStatementExtractionResult {
    /// opening + credits - debits - closing; nil when either balance is missing.
    public var reconciliationGap: Decimal? {
        guard let opening = openingBalanceNative, let closing = closingBalanceNative else { return nil }
        let net = transactions.reduce(Decimal(0)) { sum, tx in
            tx.direction == .credit ? sum + tx.amountNative : sum - tx.amountNative
        }
        return opening + net - closing
    }

    /// Money that left the account: summary debit total if printed, else row debits when rows reconcile,
    /// else opening + summary credits - closing. Nil when none of these is known.
    public var totalOutflowNative: Decimal? {
        if let statementDebitTotalNative { return statementDebitTotalNative }
        if reconciles() {
            return transactions.filter { $0.direction == .debit }.reduce(Decimal(0)) { $0 + $1.amountNative }
        }
        if let opening = openingBalanceNative, let closing = closingBalanceNative, let credits = statementCreditTotalNative {
            return opening + credits - closing
        }
        return nil
    }

    /// True when the rows tie out to the stated balances within `tolerance`.
    public func reconciles(tolerance: Decimal = 1) -> Bool {
        guard let gap = reconciliationGap else { return false }
        return abs(gap) <= tolerance
    }

    /// Picks between an AI and a heuristic extraction of the same text.
    /// AI wins unless its rows fail to reconcile and the heuristic's rows do.
    public static func preferred(ai: BankStatementExtractionResult, heuristic: BankStatementExtractionResult) -> BankStatementExtractionResult {
        if !ai.reconciles() && heuristic.reconciles() {
            return heuristic
        }
        return ai
    }

    /// Drops every balance and transaction amount that does not appear verbatim in `sourceText`.
    /// Small models copy the prompt's example values; this removes them.
    public func grounded(in sourceText: String) -> BankStatementExtractionResult {
        let present = Self.numericKeys(in: sourceText)
        func isPresent(_ value: Decimal?) -> Bool {
            guard let value else { return false }
            return present.contains(Self.key(value))
        }
        var copy = self
        copy.openingBalanceNative = isPresent(openingBalanceNative) ? openingBalanceNative : nil
        copy.closingBalanceNative = isPresent(closingBalanceNative) ? closingBalanceNative : nil
        copy.transactions = transactions.filter { isPresent($0.amountNative) }
        return copy
    }

    /// Combines AI and heuristic extraction of the same text.
    /// Balances: heuristic (label-based) first, then grounded AI. Rows: grounded AI unless the heuristic rows reconcile and the AI rows don't.
    public static func merged(
        ai: BankStatementExtractionResult,
        heuristic: BankStatementExtractionResult,
        sourceText: String
    ) -> BankStatementExtractionResult {
        let groundedAI = ai.grounded(in: sourceText)
        var aiCandidate = groundedAI
        aiCandidate.openingBalanceNative = heuristic.openingBalanceNative ?? groundedAI.openingBalanceNative
        aiCandidate.closingBalanceNative = heuristic.closingBalanceNative ?? groundedAI.closingBalanceNative

        aiCandidate.statementDebitTotalNative = heuristic.statementDebitTotalNative
        aiCandidate.statementCreditTotalNative = heuristic.statementCreditTotalNative

        var heuristicCandidate = heuristic
        heuristicCandidate.openingBalanceNative = aiCandidate.openingBalanceNative
        heuristicCandidate.closingBalanceNative = aiCandidate.closingBalanceNative

        if aiCandidate.transactions.isEmpty && !heuristicCandidate.transactions.isEmpty {
            return heuristicCandidate
        }
        return preferred(ai: aiCandidate, heuristic: heuristicCandidate)
    }

    static func numericKeys(in text: String) -> Set<String> {
        let pattern = #"(?<![\d.])\d[\d,]*(?:\.\d+)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return Set(regex.matches(in: text, range: range).compactMap { match in
            guard let r = Range(match.range, in: text) else { return nil }
            return Decimal(string: text[r].replacingOccurrences(of: ",", with: "")).map(key)
        })
    }

    /// Normalized form so 195000, 195000.0 and 1,95,000.00 compare equal.
    static func key(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: value).stringValue
    }
}

/// Protocol for on-device extraction of cashflow transactions and balances from savings bank statements.
public protocol GemmaBankStatementExtractor: Sendable {
    func extractBankStatement(
        from text: String,
        currency: CurrencyCode,
        knownSelfAccountHints: [String]
    ) async throws -> BankStatementExtractionResult
}
