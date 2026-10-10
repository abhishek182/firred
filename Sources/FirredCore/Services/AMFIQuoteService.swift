import Foundation

/// Parsed Net Asset Value record for an Indian Mutual Fund scheme from AMFI.
public struct AMFINAVRecord: Sendable, Equatable {
    public let schemeCode: String
    public let isinDivPayout: String
    public let isinDivReinvestment: String
    public let schemeName: String
    public let netAssetValue: Decimal
    public let date: Date

    public init(
        schemeCode: String,
        isinDivPayout: String,
        isinDivReinvestment: String,
        schemeName: String,
        netAssetValue: Decimal,
        date: Date
    ) {
        self.schemeCode = schemeCode
        self.isinDivPayout = isinDivPayout
        self.isinDivReinvestment = isinDivReinvestment
        self.schemeName = schemeName
        self.netAssetValue = netAssetValue
        self.date = date
    }
}

/// Service for parsing and managing AMFI (Association of Mutual Funds in India) official NAV data.
public struct AMFIQuoteService: Sendable {
    public init() {}

    /// Parses raw AMFI semicolon-delimited text lines into structured NAV records.
    /// Format: Scheme Code;ISIN Div Payout/ ISIN Growth;ISIN Div Reinvestment;Scheme Name;Net Asset Value;Date
    public func parseAMFIText(_ rawText: String) -> [String: AMFINAVRecord] {
        var results: [String: AMFINAVRecord] = [:]
        let lines = rawText.split(separator: "\n")

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd-MMM-yyyy"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")

        for line in lines {
            let tokens = line.split(separator: ";", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard tokens.count >= 6 else { continue }
            let schemeCode = tokens[0]
            guard !schemeCode.isEmpty, Int(schemeCode) != nil else { continue }

            if let nav = Decimal(string: tokens[4]) {
                let parsedDate = dateFormatter.date(from: tokens[5]) ?? Date()
                let record = AMFINAVRecord(
                    schemeCode: schemeCode,
                    isinDivPayout: tokens[1],
                    isinDivReinvestment: tokens[2],
                    schemeName: tokens[3],
                    netAssetValue: nav,
                    date: parsedDate
                )
                results[schemeCode] = record
            }
        }
        return results
    }
}
