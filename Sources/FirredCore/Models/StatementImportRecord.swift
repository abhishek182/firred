import Foundation

/// Audit record for a monthly savings/checking bank statement import.
public struct StatementImportRecord: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var accountId: UUID
    public var accountName: String
    /// Normalized to the first day of the statement's calendar month.
    public var statementMonth: Date
    public var fileName: String
    public var importedAt: Date
    public var openingBalanceNative: Decimal?
    public var closingBalanceNative: Decimal?
    public var currency: CurrencyCode
    public var totalSpendBase: Decimal
    public var totalExcludedTransfersBase: Decimal
    public var totalInflowsBase: Decimal
    public var transactionCount: Int

    public init(
        id: UUID = UUID(),
        accountId: UUID,
        accountName: String,
        statementMonth: Date,
        fileName: String,
        importedAt: Date = Date(),
        openingBalanceNative: Decimal? = nil,
        closingBalanceNative: Decimal? = nil,
        currency: CurrencyCode,
        totalSpendBase: Decimal,
        totalExcludedTransfersBase: Decimal,
        totalInflowsBase: Decimal,
        transactionCount: Int
    ) {
        self.id = id
        self.accountId = accountId
        self.accountName = accountName
        self.statementMonth = statementMonth
        self.fileName = fileName
        self.importedAt = importedAt
        self.openingBalanceNative = openingBalanceNative
        self.closingBalanceNative = closingBalanceNative
        self.currency = currency
        self.totalSpendBase = totalSpendBase
        self.totalExcludedTransfersBase = totalExcludedTransfersBase
        self.totalInflowsBase = totalInflowsBase
        self.transactionCount = transactionCount
    }
}
