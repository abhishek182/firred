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

    public init(
        institution: String = "Savings Bank",
        openingBalanceNative: Decimal? = nil,
        closingBalanceNative: Decimal? = nil,
        statementMonth: Date = Date(),
        transactions: [ExtractedBankTransaction] = [],
        usedOnDeviceAI: Bool = false
    ) {
        self.institution = institution
        self.openingBalanceNative = openingBalanceNative
        self.closingBalanceNative = closingBalanceNative
        self.statementMonth = statementMonth
        self.transactions = transactions
        self.usedOnDeviceAI = usedOnDeviceAI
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
