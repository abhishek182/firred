import Foundation

/// Parser for Zerodha Kite and Console holdings CSV exports.
public struct ZerodhaCSVParser: Sendable {
    public init() {}

    public func canParse(csvText: String) -> Bool {
        let normalized = csvText.lowercased()
        let containsInstrument = normalized.contains("instrument")
        let containsConsole = normalized.contains("isin") && (normalized.contains("quantity") || normalized.contains("qty"))
        let containsKite = (normalized.contains("qty.") || normalized.contains("qty")) &&
                           (normalized.contains("avg. cost") || normalized.contains("avg cost") || normalized.contains("ltp"))
        return containsInstrument && (containsConsole || containsKite)
    }

    public func parse(csvText: String, accountName: String = "Zerodha Demat") throws -> StatementParseResult {
        let lines = csvText.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else {
            return StatementParseResult(
                fileName: "Zerodha_Holdings.csv",
                format: .zerodhaCSV,
                accounts: []
            )
        }

        // Header parsing
        let headerRow = parseCSVLine(lines[0])
        var colMap: [String: Int] = [:]
        for (idx, col) in headerRow.enumerated() {
            let key = col.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespacesAndNewlines)).lowercased()
            colMap[key] = idx
        }

        let instrumentIdx = colMap["instrument"]
        let isinIdx = colMap["isin"]
        let qtyIdx = colMap["quantity available"] ?? colMap["quantity"] ?? colMap["qty."] ?? colMap["qty"]
        let avgPriceIdx = colMap["average price"] ?? colMap["avg. price"] ?? colMap["avg price"] ?? colMap["avg. cost"] ?? colMap["avg cost"]
        let lastPriceIdx = colMap["previous closing price"] ?? colMap["last price"] ?? colMap["close price"] ?? colMap["current price"] ?? colMap["ltp"]

        guard let instIdx = instrumentIdx, let qIdx = qtyIdx, let avgIdx = avgPriceIdx else {
            throw StatementParseError.invalidHeader("Missing required Zerodha columns: Instrument, Quantity, Average Price")
        }

        var holdings: [ParsedHolding] = []
        let warnings: [String] = []

        for lineIdx in 1..<lines.count {
            let cols = parseCSVLine(lines[lineIdx])
            guard cols.count > max(instIdx, qIdx, avgIdx) else { continue }

            let instrument = cols[instIdx].trimmingCharacters(in: .whitespaces)
            guard !instrument.isEmpty else { continue }

            let isin = (isinIdx != nil && cols.count > isinIdx!) ? cols[isinIdx!].trimmingCharacters(in: .whitespaces) : nil

            let quantityStr = cleanNumber(cols[qIdx])
            let avgPriceStr = cleanNumber(cols[avgIdx])
            let lastPriceStr = (lastPriceIdx != nil && cols.count > lastPriceIdx!) ? cleanNumber(cols[lastPriceIdx!]) : avgPriceStr

            guard let quantity = Decimal(string: quantityStr), quantity > 0 else { continue }
            let avgCost = Decimal(string: avgPriceStr) ?? Decimal.zero
            let currentPrice = Decimal(string: lastPriceStr) ?? avgCost

            let upperInst = instrument.uppercased()
            let isMF = (isin?.starts(with: "INF") == true) || upperInst.contains("MF") || upperInst.contains("MUTUAL FUND")
            let isSGB = upperInst.contains("SGB") || upperInst.hasPrefix("SGB")
            let isGold = upperInst.contains("GOLD") || isSGB
            let isGovtSec = upperInst.hasSuffix("-GS") || upperInst.hasSuffix("-TB") || upperInst.contains("GSEC")

            let category: InstrumentCategory
            if isSGB {
                category = .inSGB
            } else if isGold {
                category = .preciousMetals
            } else if isGovtSec {
                category = .inFixedDeposit
            } else if isMF {
                category = .inMutualFundDirect
            } else {
                category = .inDirectEquity
            }

            let parsed = ParsedHolding(
                symbolOrIdentifier: instrument,
                name: instrument,
                isin: isin,
                quantity: quantity,
                averageCostBasisNative: avgCost,
                currentPriceNative: currentPrice,
                nativeCurrency: .inr,
                jurisdiction: .india,
                category: category,
                liquidityTier: .standardT3
            )
            holdings.append(parsed)
        }

        let account = ParsedAccount(
            name: accountName,
            institution: "Zerodha",
            jurisdiction: .india,
            nativeCurrency: .inr,
            primaryCategory: .inDirectEquity,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: "Zerodha_Holdings.csv",
            format: .zerodhaCSV,
            accounts: [account],
            warnings: warnings
        )
    }

    private func parseCSVLine(_ line: String) -> [String] {
        var results: [String] = []
        var currentToken = ""
        var insideQuotes = false

        for char in line {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                results.append(currentToken)
                currentToken = ""
            } else {
                currentToken.append(char)
            }
        }
        results.append(currentToken)
        return results.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces)) }
    }

    private func cleanNumber(_ raw: String) -> String {
        raw.replacingOccurrences(of: ",", with: "")
           .replacingOccurrences(of: "₹", with: "")
           .replacingOccurrences(of: "$", with: "")
           .trimmingCharacters(in: .whitespaces)
    }
}
