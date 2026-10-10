import Foundation

/// Categorization of investment instruments and tax wrappers across jurisdictions.
public enum InstrumentCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    // United States Instruments
    case usStockOrETF = "US_EQUITY"
    case us401k = "US_401K"
    case usTraditionalIRA = "US_TRAD_IRA"
    case usRothIRA = "US_ROTH_IRA"
    case usTreasuryBill = "US_TBILL"

    // Indian Instruments
    case inMutualFundDirect = "IN_MF_DIRECT"
    case inDirectEquity = "IN_EQUITY"
    case inPPF = "IN_PPF"
    case inEPF = "IN_EPF"
    case inNPS = "IN_NPS"
    case inSGB = "IN_SGB"
    case inFixedDeposit = "IN_FD"

    // Global / Universal Instruments
    case cashSavings = "CASH"
    case ucitsETF = "UCITS_ETF"
    case realEstate = "REAL_ESTATE"
    case preciousMetals = "METALS"
    case crypto = "CRYPTO"
    case other = "OTHER"

    public var id: String { rawValue }

    public var defaultJurisdiction: CountryJurisdiction {
        switch self {
        case .usStockOrETF, .us401k, .usTraditionalIRA, .usRothIRA, .usTreasuryBill:
            return .unitedStates
        case .inMutualFundDirect, .inDirectEquity, .inPPF, .inEPF, .inNPS, .inSGB, .inFixedDeposit:
            return .india
        case .ucitsETF:
            return .europeanUnion
        case .cashSavings, .realEstate, .preciousMetals, .crypto, .other:
            return .global
        }
    }

    public var displayName: String {
        switch self {
        case .usStockOrETF: return "US Stocks & ETFs"
        case .us401k: return "US 401(k) / 403(b)"
        case .usTraditionalIRA: return "US Traditional IRA"
        case .usRothIRA: return "US Roth IRA"
        case .usTreasuryBill: return "US Treasury Bills"
        case .inMutualFundDirect: return "India Direct Mutual Fund"
        case .inDirectEquity: return "India Listed Equity (NSE/BSE)"
        case .inPPF: return "India Public Provident Fund (PPF)"
        case .inEPF: return "India Employees' Provident Fund (EPF)"
        case .inNPS: return "India National Pension System (NPS)"
        case .inSGB: return "India Sovereign Gold Bonds (SGB)"
        case .inFixedDeposit: return "India Fixed Deposit (FD)"
        case .cashSavings: return "Cash & Money Market"
        case .ucitsETF: return "UCITS Ireland ETF"
        case .realEstate: return "Real Estate"
        case .preciousMetals: return "Precious Metals"
        case .crypto: return "Crypto Assets"
        case .other: return "Other Investment"
        }
    }
}
