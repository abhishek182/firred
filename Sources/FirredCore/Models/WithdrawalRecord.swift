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

/// A logged withdrawal or decumulation event from a specific account.
public struct WithdrawalRecord: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var date: Date
    public var amountNative: Decimal
    public var currency: CurrencyCode
    public var amountInBaseCurrency: Decimal
    public var sourceAccountId: UUID
    public var sourceAccountName: String
    public var sourceJurisdiction: CountryJurisdiction
    public var expenseType: ExpenseType
    public var category: String
    public var notes: String

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        amountNative: Decimal,
        currency: CurrencyCode,
        amountInBaseCurrency: Decimal,
        sourceAccountId: UUID,
        sourceAccountName: String,
        sourceJurisdiction: CountryJurisdiction,
        expenseType: ExpenseType,
        category: String,
        notes: String = ""
    ) {
        self.id = id
        self.date = date
        self.amountNative = amountNative
        self.currency = currency
        self.amountInBaseCurrency = amountInBaseCurrency
        self.sourceAccountId = sourceAccountId
        self.sourceAccountName = sourceAccountName
        self.sourceJurisdiction = sourceJurisdiction
        self.expenseType = expenseType
        self.category = category
        self.notes = notes
    }
}
