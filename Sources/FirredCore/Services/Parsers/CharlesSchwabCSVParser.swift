import Foundation

/// Parser for Charles Schwab positions CSV exports.
public struct CharlesSchwabCSVParser: Sendable {
    public init() {}

    public func canParse(csvText: String) -> Bool {
        let normalized = csvText.lowercased()
        let hasSchwabMention = normalized.contains("schwab") || normalized.contains("positions for")
        let hasHeaders = normalized.contains("symbol") &&
                         normalized.contains("description") &&
                         normalized.contains("quantity") &&
                         (normalized.contains("cost basis") || normalized.contains("market value"))
        return hasSchwabMention || hasHeaders
    }

    public func parse(csvText: String, accountName: String = "Charles Schwab Brokerage") throws -> StatementParseResult {
        let lines = csvText.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else {
            return StatementParseResult(
                fileName: "Schwab_Positions.csv",
                format: .charlesSchwabCSV,
                accounts: []
            )
        }

        // Find header index
        var headerIndex: Int?
        var extractedAccountName = accountName

        for (idx, line) in lines.enumerated() {
            let lower = line.lowercased()
            if lower.contains("positions for account") || lower.contains("account:") {
                // Try to extract account number/name from metadata line
                let parts = line.components(separatedBy: ",")
                if let first = parts.first, !first.isEmpty {
                    extractedAccountName = first.replacingOccurrences(of: "\"", with: "").trimmingCharacters(in: .whitespaces)
                }
            }
            if lower.contains("symbol") && lower.contains("description") && lower.contains("quantity") {
                headerIndex = idx
                break
            }
        }

        guard let hIdx = headerIndex else {
            throw StatementParseError.invalidHeader("Could not find Charles Schwab header row containing Symbol, Description, Quantity.")
        }

        let headerRow = parseCSVLine(lines[hIdx])
        var colMap: [String: Int] = [:]
        for (idx, col) in headerRow.enumerated() {
            colMap[col.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = idx
        }

        let symbolIdx = colMap["symbol"]
        let descIdx = colMap["description"]
        let qtyIdx = colMap["quantity"]
        let priceIdx = colMap["price"]
        let costBasisIdx = colMap["cost basis"]

        guard let sIdx = symbolIdx, let qIdx = qtyIdx else {
            throw StatementParseError.invalidHeader("Missing required Schwab columns: Symbol, Quantity.")
        }

        var holdings: [ParsedHolding] = []

        for lineIdx in (hIdx + 1)..<lines.count {
            let line = lines[lineIdx]
            if line.lowercased().starts(with: "\"account total") || line.lowercased().starts(with: "total") {
                break
            }

            let cols = parseCSVLine(line)
            guard cols.count > max(sIdx, qIdx) else { continue }

            let symbol = cols[sIdx].trimmingCharacters(in: .whitespaces)
            let desc = (descIdx != nil && cols.count > descIdx!) ? cols[descIdx!].trimmingCharacters(in: .whitespaces) : symbol

            // Skip total rows or empty symbols
            guard !symbol.isEmpty, symbol.uppercased() != "TOTAL", !symbol.lowercased().contains("account total") else { continue }

            let qtyStr = cleanNumber(cols[qIdx])
            guard let quantity = Decimal(string: qtyStr), quantity > 0 else { continue }

            let price: Decimal
            if let pIdx = priceIdx, cols.count > pIdx {
                price = Decimal(string: cleanNumber(cols[pIdx])) ?? Decimal.zero
            } else {
                price = Decimal.zero
            }

            let costBasis: Decimal
            if let cbIdx = costBasisIdx, cols.count > cbIdx {
                let totalCost = Decimal(string: cleanNumber(cols[cbIdx])) ?? Decimal.zero
                costBasis = quantity > 0 ? (totalCost / quantity) : Decimal.zero
            } else {
                costBasis = price
            }

            // Liquidity tier & Category mapping
            let upperSymbol = symbol.uppercased()
            let isCashEquivalent = upperSymbol == "SWVXX" || upperSymbol == "SGOV" || upperSymbol == "BIL" || upperSymbol.contains("CASH")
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
            name: extractedAccountName,
            institution: "Charles Schwab",
            jurisdiction: .unitedStates,
            nativeCurrency: .usd,
            primaryCategory: .usStockOrETF,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: "Schwab_Positions.csv",
            format: .charlesSchwabCSV,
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
