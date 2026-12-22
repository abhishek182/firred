import Foundation

/// Categorization of retirement expenditures.
public enum ExpenseType: String, Codable, Sendable, CaseIterable, Identifiable {
    case essentialBaseline = "ESSENTIAL"
    case discretionary = "DISCRETIONARY"
    case oneOffCapital = "ONE_OFF_CAPITAL"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .essentialBaseline: return "Essential Baseline (Living/Housing/Food)"
        case .discretionary: return "Discretionary (Travel/Hobbies/Luxury)"
        case .oneOffCapital: return "One-off Capital (Vehicle/Renovation)"
        }
    }
}

/// Origin of a withdrawal record in the ledger.
public enum WithdrawalSourceKind: String, Codable, Sendable, CaseIterable {
    case manual = "MANUAL"
    case bankStatementImport = "BANK_STATEMENT"
    /// Credit from the portfolio (MF redemption, broker payout, FD maturity) found by transfer matching.
    /// Money crossing into spending accounts, not spending itself.
    case portfolioWithdrawal = "PORTFOLIO_WITHDRAWAL"
}

/// A logged withdrawal or decumulation event from a specific account.
public struct WithdrawalRecord: Codable, Sendable, Identifiable, Equatable, BaseCurrencyRecorded {
    public var id: UUID
    public var date: Date
    public var amountNative: Decimal
    public var currency: CurrencyCode
    /// Value at entry in `recordedBaseCurrency`. Read it through `amount(in:converter:)`.
    public var amountInBaseCurrency: Decimal
    public var recordedBaseCurrency: CurrencyCode?
    public var sourceAccountId: UUID
    public var sourceAccountName: String
    public var sourceJurisdiction: CountryJurisdiction
    public var expenseType: ExpenseType
    public var category: String
    public var notes: String
    public var sourceKind: WithdrawalSourceKind
    public var statementImportId: UUID?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        amountNative: Decimal,
        currency: CurrencyCode,
        amountInBaseCurrency: Decimal,
        recordedBaseCurrency: CurrencyCode? = nil,
        sourceAccountId: UUID,
        sourceAccountName: String,
        sourceJurisdiction: CountryJurisdiction,
        expenseType: ExpenseType,
        category: String,
        notes: String = "",
        sourceKind: WithdrawalSourceKind = .manual,
        statementImportId: UUID? = nil
    ) {
        self.id = id
        self.date = date
        self.amountNative = amountNative
        self.currency = currency
        self.amountInBaseCurrency = amountInBaseCurrency
        self.recordedBaseCurrency = recordedBaseCurrency
        self.sourceAccountId = sourceAccountId
        self.sourceAccountName = sourceAccountName
        self.sourceJurisdiction = sourceJurisdiction
        self.expenseType = expenseType
        self.category = category
        self.notes = notes
        self.sourceKind = sourceKind
        self.statementImportId = statementImportId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.date = try container.decode(Date.self, forKey: .date)
        self.amountNative = try container.decode(Decimal.self, forKey: .amountNative)
        self.currency = try container.decode(CurrencyCode.self, forKey: .currency)
        self.amountInBaseCurrency = try container.decode(Decimal.self, forKey: .amountInBaseCurrency)
        self.recordedBaseCurrency = try container.decodeIfPresent(CurrencyCode.self, forKey: .recordedBaseCurrency)
        self.sourceAccountId = try container.decode(UUID.self, forKey: .sourceAccountId)
        self.sourceAccountName = try container.decode(String.self, forKey: .sourceAccountName)
        self.sourceJurisdiction = try container.decode(CountryJurisdiction.self, forKey: .sourceJurisdiction)
        self.expenseType = try container.decode(ExpenseType.self, forKey: .expenseType)
        self.category = try container.decode(String.self, forKey: .category)
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        self.sourceKind = try container.decodeIfPresent(WithdrawalSourceKind.self, forKey: .sourceKind) ?? .manual
        self.statementImportId = try container.decodeIfPresent(UUID.self, forKey: .statementImportId)
    }
}
