import Foundation

/// Direction of a cashflow event in a savings or checking account statement.
public enum TransactionDirection: String, Codable, Sendable, CaseIterable {
    case debit = "DEBIT"
    case credit = "CREDIT"
}

/// Payment rail or instrument channel detected from a bank statement narration.
public enum PaymentChannel: String, Codable, Sendable, CaseIterable, Identifiable {
    case upi = "UPI"
    case creditCardBill = "CC_BILL"
    case neftImpsRtgs = "NEFT_IMPS"
    case atmDebitCard = "DEBIT_CARD"
    case achWire = "ACH_WIRE"
    case interestDividend = "INTEREST"
    case other = "OTHER"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .upi: return "UPI"
        case .creditCardBill: return "Credit Card Bill"
        case .neftImpsRtgs: return "NEFT / IMPS / RTGS"
        case .atmDebitCard: return "ATM / Debit Card"
        case .achWire: return "ACH / Wire"
        case .interestDividend: return "Interest / Dividend"
        case .other: return "Other"
        }
    }
}

/// High-level spending or cashflow classification for a bank transaction.
public enum SpendCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case creditCardBill = "CREDIT_CARD_BILL"
    case upiEveryday = "UPI_EVERYDAY"
    case housingUtilities = "HOUSING_UTILITIES"
    case foodDining = "FOOD_DINING"
    case travelLeisure = "TRAVEL_LEISURE"
    case healthMedical = "HEALTH_MEDICAL"
    case shopping = "SHOPPING"
    case oneOffCapital = "ONE_OFF_CAPITAL"
    case selfTransfer = "SELF_TRANSFER"
    case investmentTransfer = "INVESTMENT_TRANSFER"
    case incomeInflow = "INCOME_INFLOW"
    case otherSpend = "OTHER_SPEND"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .creditCardBill: return "Credit Card Bills"
        case .upiEveryday: return "UPI & Everyday"
        case .housingUtilities: return "Housing & Utilities"
        case .foodDining: return "Food & Dining"
        case .travelLeisure: return "Travel & Leisure"
        case .healthMedical: return "Health & Medical"
        case .shopping: return "Shopping"
        case .oneOffCapital: return "One-off Capital"
        case .selfTransfer: return "Self Transfer (Excluded)"
        case .investmentTransfer: return "Investment Transfer (Excluded)"
        case .incomeInflow: return "Income / Inflow (Excluded)"
        case .otherSpend: return "Other Spend"
        }
    }

    /// Whether this category represents non-spend cash movement (e.g., self-transfers or investments).
    public var isDefaultExcludedFromSpend: Bool {
        switch self {
        case .selfTransfer, .investmentTransfer, .incomeInflow:
            return true
        default:
            return false
        }
    }

    /// Maps a spending category to Firred's decumulation ExpenseType.
    public var expenseType: ExpenseType {
        switch self {
        case .housingUtilities, .healthMedical, .upiEveryday:
            return .essentialBaseline
        case .oneOffCapital:
            return .oneOffCapital
        default:
            return .discretionary
        }
    }
}

/// Individual transaction extracted from a savings/checking bank statement.
public struct BankTransaction: Codable, Sendable, Identifiable, Equatable, BaseCurrencyRecorded {
    public var id: UUID
    public var accountId: UUID
    public var accountName: String
    public var date: Date
    public var narration: String
    public var merchantOrCounterparty: String
    public var amountNative: Decimal
    public var currency: CurrencyCode
    /// Value at entry in `recordedBaseCurrency`. Read it through `amount(in:converter:)`.
    public var amountInBaseCurrency: Decimal
    public var recordedBaseCurrency: CurrencyCode?
    public var direction: TransactionDirection
    public var channel: PaymentChannel
    public var spendCategory: SpendCategory
    public var isExcludedFromSpend: Bool
    public var statementImportId: UUID

    public init(
        id: UUID = UUID(),
        accountId: UUID,
        accountName: String,
        date: Date,
        narration: String,
        merchantOrCounterparty: String = "",
        amountNative: Decimal,
        currency: CurrencyCode,
        amountInBaseCurrency: Decimal,
        recordedBaseCurrency: CurrencyCode? = nil,
        direction: TransactionDirection,
        channel: PaymentChannel,
        spendCategory: SpendCategory,
        isExcludedFromSpend: Bool? = nil,
        statementImportId: UUID
    ) {
        self.id = id
        self.accountId = accountId
        self.accountName = accountName
        self.date = date
        self.narration = narration
        self.merchantOrCounterparty = merchantOrCounterparty.isEmpty ? narration : merchantOrCounterparty
        self.amountNative = amountNative
        self.currency = currency
        self.amountInBaseCurrency = amountInBaseCurrency
        self.recordedBaseCurrency = recordedBaseCurrency
        self.direction = direction
        self.channel = channel
        self.spendCategory = spendCategory
        self.isExcludedFromSpend = isExcludedFromSpend ?? (direction == .credit || spendCategory.isDefaultExcludedFromSpend)
        self.statementImportId = statementImportId
    }
}
