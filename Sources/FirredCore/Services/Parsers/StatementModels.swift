import Foundation

/// Represents a financial holding extracted from an imported statement or broker export.
public struct ParsedHolding: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var symbolOrIdentifier: String
    public var name: String
    public var isin: String?
    public var folioNumber: String?
    public var quantity: Decimal
    public var averageCostBasisNative: Decimal
    public var currentPriceNative: Decimal
    public var nativeCurrency: CurrencyCode
    public var jurisdiction: CountryJurisdiction
    public var category: InstrumentCategory
    public var liquidityTier: LiquidityTier

    public init(
        id: UUID = UUID(),
        symbolOrIdentifier: String,
        name: String,
        isin: String? = nil,
        folioNumber: String? = nil,
        quantity: Decimal,
        averageCostBasisNative: Decimal,
        currentPriceNative: Decimal,
        nativeCurrency: CurrencyCode,
        jurisdiction: CountryJurisdiction,
        category: InstrumentCategory,
        liquidityTier: LiquidityTier
    ) {
        self.id = id
        self.symbolOrIdentifier = symbolOrIdentifier
        self.name = name
        self.isin = isin
        self.folioNumber = folioNumber
        self.quantity = quantity
        self.averageCostBasisNative = averageCostBasisNative
        self.currentPriceNative = currentPriceNative
        self.nativeCurrency = nativeCurrency
        self.jurisdiction = jurisdiction
        self.category = category
        self.liquidityTier = liquidityTier
    }

    /// Aggregate market value in native currency.
    public var marketValueNative: Decimal {
        quantity * currentPriceNative
    }

    /// Total cost basis in native currency.
    public var totalCostBasisNative: Decimal {
        quantity * averageCostBasisNative
    }

    /// Converts this parsed holding into a persistent core `Holding`.
    public func toHolding() -> Holding {
        Holding(
            id: id,
            symbolOrIdentifier: symbolOrIdentifier,
            name: name,
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            category: category,
            quantity: quantity,
            averageCostBasisNative: averageCostBasisNative,
            currentPriceNative: currentPriceNative,
            lastPriceUpdate: Date()
        )
    }
}

/// Represents an account or portfolio bucket extracted from an imported file.
public struct ParsedAccount: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var name: String
    public var institution: String
    public var accountNumber: String?
    public var jurisdiction: CountryJurisdiction
    public var nativeCurrency: CurrencyCode
    public var primaryCategory: InstrumentCategory
    public var liquidityTier: LiquidityTier
    public var confidence: Double
    public var holdings: [ParsedHolding]

    public init(
        id: UUID = UUID(),
        name: String,
        institution: String,
        accountNumber: String? = nil,
        jurisdiction: CountryJurisdiction,
        nativeCurrency: CurrencyCode,
        primaryCategory: InstrumentCategory,
        liquidityTier: LiquidityTier,
        confidence: Double = 1.0,
        holdings: [ParsedHolding] = []
    ) {
        self.id = id
        self.name = name
        self.institution = institution
        self.accountNumber = accountNumber
        self.jurisdiction = jurisdiction
        self.nativeCurrency = nativeCurrency
        self.primaryCategory = primaryCategory
        self.liquidityTier = liquidityTier
        self.confidence = confidence
        self.holdings = holdings
    }

    /// Total valuation of all holdings in this parsed account in its native currency.
    public var totalBalanceNative: Decimal {
        holdings.reduce(Decimal.zero) { $0 + $1.marketValueNative }
    }

    /// Converts this parsed account into a persistent core `Account`.
    public func toAccount() -> Account {
        Account(
            id: id,
            name: name,
            institution: institution,
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            primaryCategory: primaryCategory,
            liquidityTier: liquidityTier,
            isLiquidForFIRE: liquidityTier.isImmediatelyRealizable,
            holdings: holdings.map { $0.toHolding() }
        )
    }
}

/// Supported statement and broker export file formats.
public enum StatementSourceFormat: String, Sendable, Codable, CaseIterable {
    case camsCASPDF = "CAMS / KFintech CAS (PDF)"
    case indMoneyPDF = "INDmoney Depository Statement (PDF)"
    case zerodhaCSV = "Zerodha Holdings (CSV)"
    case indMoneyCSV = "INDmoney Holdings (CSV)"
    case charlesSchwabCSV = "Charles Schwab Positions (CSV)"
    case merrillLynchCSV = "Merrill Lynch Holdings (CSV)"
    case genericCSV = "Generic Holdings (CSV)"
    case xlsxWorkbook = "Excel Workbook (XLSX)"
}

/// The result returned after analyzing and parsing an imported file.
public struct StatementParseResult: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var fileName: String
    public var format: StatementSourceFormat
    public var accounts: [ParsedAccount]
    public var warnings: [String]
    public var parsedAt: Date

    public init(
        id: UUID = UUID(),
        fileName: String,
        format: StatementSourceFormat,
        accounts: [ParsedAccount],
        warnings: [String] = [],
        parsedAt: Date = Date()
    ) {
        self.id = id
        self.fileName = fileName
        self.format = format
        self.accounts = accounts
        self.warnings = warnings
        self.parsedAt = parsedAt
    }

    /// Total number of individual holdings parsed across all accounts in this file.
    public var totalHoldingCount: Int {
        accounts.reduce(0) { $0 + $1.holdings.count }
    }
}

/// Errors encountered while reading or parsing financial statements.
public enum StatementParseError: LocalizedError, Sendable {
    case unsupportedFormat(String)
    case passwordProtected(String)
    case invalidPassword(String)
    case invalidHeader(String)
    case unreadableFile(String)
    case emptyContent

    public var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let msg): return "Unsupported statement format: \(msg)"
        case .passwordProtected(let msg): return "PDF is password protected: \(msg)"
        case .invalidPassword(let msg): return "Invalid password for statement: \(msg)"
        case .invalidHeader(let msg): return "Invalid or missing table columns: \(msg)"
        case .unreadableFile(let msg): return "Could not read file: \(msg)"
        case .emptyContent: return "The statement file has no extractable records."
        }
    }
}

