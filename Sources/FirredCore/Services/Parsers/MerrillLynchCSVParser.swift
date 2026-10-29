import Foundation

/// Parser for Merrill Lynch / Merrill Edge holdings CSV exports.
public struct MerrillLynchCSVParser: Sendable {
    public init() {}

    public func canParse(csvText: String) -> Bool {
        let normalized = csvText.lowercased()
        let hasMerrill = normalized.contains("merrill") || normalized.contains("ml.com") || normalized.contains("bank of america")
        let hasColumns = normalized.contains("symbol") &&
                         (normalized.contains("description") || normalized.contains("security name")) &&
                         normalized.contains("quantity") &&
                         (normalized.contains("total value") || normalized.contains("value") || normalized.contains("current price"))
        return hasMerrill || hasColumns
    }

    public func parse(csvText: String, accountName: String = "Merrill Lynch Portfolio") throws -> StatementParseResult {
        let lines = csvText.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else {
            return StatementParseResult(
                fileName: "Merrill_Holdings.csv",
                format: .merrillLynchCSV,
                accounts: []
            )
        }

        var headerIndex: Int?
        var extractedAccount = accountName

        for (idx, line) in lines.enumerated() {
            let lower = line.lowercased()
            if lower.contains("account:") || lower.contains("account number:") || lower.contains("holdings for") {
                let parts = line.components(separatedBy: ",")
                if let first = parts.first, !first.isEmpty {
                    extractedAccount = first.replacingOccurrences(of: "\"", with: "").trimmingCharacters(in: .whitespaces)
                }
            }
            if lower.contains("symbol") && (lower.contains("quantity") || lower.contains("shares")) {
                headerIndex = idx
                break
            }
        }

        guard let hIdx = headerIndex else {
            throw StatementParseError.invalidHeader("Could not find Merrill Lynch header row containing Symbol and Quantity.")
        }

        let headerRow = parseCSVLine(lines[hIdx])
        var colMap: [String: Int] = [:]
        for (idx, col) in headerRow.enumerated() {
            colMap[col.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = idx
        }

        let symbolIdx = colMap["symbol"] ?? colMap["ticker"]
        let descIdx = colMap["description"] ?? colMap["security name"] ?? colMap["security description"]
        let qtyIdx = colMap["quantity"] ?? colMap["shares"]
        let priceIdx = colMap["current price"] ?? colMap["price"] ?? colMap["last price"]
        let costBasisIdx = colMap["cost basis"] ?? colMap["total cost"] ?? colMap["cost"]
        let valueIdx = colMap["total value"] ?? colMap["current value"] ?? colMap["value"]

        guard let sIdx = symbolIdx, let qIdx = qtyIdx else {
            throw StatementParseError.invalidHeader("Missing required Merrill columns: Symbol, Quantity.")
        }

        var holdings: [ParsedHolding] = []

        for lineIdx in (hIdx + 1)..<lines.count {
            let line = lines[lineIdx]
            let lower = line.lowercased()
            if lower.starts(with: "\"total") || lower.starts(with: "total") || lower.contains("portfolio total") {
                break
            }

            let cols = parseCSVLine(line)
            guard cols.count > max(sIdx, qIdx) else { continue }

            let symbol = cols[sIdx].trimmingCharacters(in: .whitespaces)
            let desc = (descIdx != nil && cols.count > descIdx!) ? cols[descIdx!].trimmingCharacters(in: .whitespaces) : symbol

            guard !symbol.isEmpty, symbol.uppercased() != "TOTAL", !symbol.uppercased().contains("SUMMARY") else { continue }

            let qtyStr = cleanNumber(cols[qIdx])
            guard let quantity = Decimal(string: qtyStr), quantity > 0 else { continue }

            var price: Decimal = Decimal.zero
            if let pIdx = priceIdx, cols.count > pIdx {
                price = Decimal(string: cleanNumber(cols[pIdx])) ?? Decimal.zero
            }

            var costBasis: Decimal = Decimal.zero
            if let cbIdx = costBasisIdx, cols.count > cbIdx {
                let totalCost = Decimal(string: cleanNumber(cols[cbIdx])) ?? Decimal.zero
                costBasis = quantity > 0 ? (totalCost / quantity) : Decimal.zero
            } else {
                costBasis = price
            }

            if price == Decimal.zero, let vIdx = valueIdx, cols.count > vIdx {
                let totalVal = Decimal(string: cleanNumber(cols[vIdx])) ?? Decimal.zero
                if quantity > 0 {
                    price = totalVal / quantity
                }
            }

            let upperSymbol = symbol.uppercased()
            let isCashEquivalent = upperSymbol.contains("CASH") || upperSymbol == "TMCXX" || upperSymbol == "BIL" || upperSymbol == "SGOV"
            let category: InstrumentCategory = isCashEquivalent ? .cashSavings : .usStockOrETF
            let tier: LiquidityTier = isCashEquivalent ? .instant : .standardT3

            let parsed = ParsedHolding(
                symbolOrIdentifier: symbol,
                name: !desc.isEmpty ? desc : symbol,
                quantity: quantity,
                averageCostBasisNative: costBasis,
                currentPriceNative: price,
                nativeCurrency: .usd,
                jurisdiction: .unitedStates,
                category: category,
                liquidityTier: tier
            )
            holdings.append(parsed)
        }

        let account = ParsedAccount(
            name: extractedAccount,
            institution: "Merrill Lynch",
            jurisdiction: .unitedStates,
            nativeCurrency: .usd,
            primaryCategory: .usStockOrETF,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: "Merrill_Holdings.csv",
            format: .merrillLynchCSV,
            accounts: [account]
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
           .replacingOccurrences(of: "$", with: "")
           .replacingOccurrences(of: "--", with: "0")
           .trimmingCharacters(in: .whitespaces)
    }
}
