import Foundation

/// Parser for INDmoney export CSVs (supports both US Stocks and Indian MF/Stock positions).
public struct INDmoneyCSVParser: Sendable {
    public init() {}

    public func canParse(csvText: String) -> Bool {
        let normalized = csvText.lowercased()
        let hasIND = normalized.contains("indmoney") || normalized.contains("ind money")
        let hasColumns = (normalized.contains("symbol") || normalized.contains("company name") || normalized.contains("fund name")) &&
                         (normalized.contains("shares") || normalized.contains("units") || normalized.contains("quantity")) &&
                         (normalized.contains("current value") || normalized.contains("invested amount") || normalized.contains("average price"))
        return hasIND || hasColumns
    }

    public func parse(csvText: String, accountName: String = "INDmoney Portfolio") throws -> StatementParseResult {
        let lines = csvText.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else {
            return StatementParseResult(
                fileName: "INDmoney_Holdings.csv",
                format: .indMoneyCSV,
                accounts: []
            )
        }

        // Find header row (some INDmoney exports have title rows on top)
        var headerIndex = 0
        for (idx, line) in lines.prefix(5).enumerated() {
            let lower = line.lowercased()
            if (lower.contains("symbol") || lower.contains("name") || lower.contains("instrument")) &&
               (lower.contains("quantity") || lower.contains("shares") || lower.contains("units")) {
                headerIndex = idx
                break
            }
        }

        let headerRow = parseCSVLine(lines[headerIndex])
        var colMap: [String: Int] = [:]
        for (idx, col) in headerRow.enumerated() {
            colMap[col.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = idx
        }

        let symbolIdx = colMap["symbol"] ?? colMap["ticker"] ?? colMap["code"]
        let nameIdx = colMap["company name"] ?? colMap["fund name"] ?? colMap["name"] ?? colMap["instrument"] ?? symbolIdx
        let isinIdx = colMap["isin"]
        let qtyIdx = colMap["shares"] ?? colMap["units"] ?? colMap["quantity"] ?? colMap["qty"]
        let avgPriceIdx = colMap["average price"] ?? colMap["avg buy price"] ?? colMap["avg price"] ?? colMap["buy price"]
        let currentValueIdx = colMap["current value"] ?? colMap["market value"] ?? colMap["present value"]
        let currentPriceIdx = colMap["current price"] ?? colMap["cmp"] ?? colMap["last price"]

        guard let qIdx = qtyIdx, (symbolIdx != nil || nameIdx != nil) else {
            throw StatementParseError.invalidHeader("Unable to detect INDmoney columns for symbol/name and quantity.")
        }

        var holdings: [ParsedHolding] = []

        for lineIdx in (headerIndex + 1)..<lines.count {
            let cols = parseCSVLine(lines[lineIdx])
            guard cols.count > qIdx else { continue }

            let symbol = (symbolIdx != nil && cols.count > symbolIdx!) ? cols[symbolIdx!].trimmingCharacters(in: .whitespaces) : ""
            let name = (nameIdx != nil && cols.count > nameIdx!) ? cols[nameIdx!].trimmingCharacters(in: .whitespaces) : symbol
            let isin = (isinIdx != nil && cols.count > isinIdx!) ? cols[isinIdx!].trimmingCharacters(in: .whitespaces) : nil

            guard !name.isEmpty || !symbol.isEmpty else { continue }

            let qtyStr = cleanNumber(cols[qIdx])
            guard let quantity = Decimal(string: qtyStr), quantity > 0 else { continue }

            let avgCost: Decimal
            if let aIdx = avgPriceIdx, cols.count > aIdx {
                avgCost = Decimal(string: cleanNumber(cols[aIdx])) ?? Decimal.zero
            } else {
                avgCost = Decimal.zero
            }

            var currentPrice: Decimal = Decimal.zero
            if let cpIdx = currentPriceIdx, cols.count > cpIdx {
                currentPrice = Decimal(string: cleanNumber(cols[cpIdx])) ?? Decimal.zero
            } else if let cvIdx = currentValueIdx, cols.count > cvIdx, let curVal = Decimal(string: cleanNumber(cols[cvIdx])), quantity > 0 {
                currentPrice = curVal / quantity
            } else {
                currentPrice = avgCost
            }

            // Determine if US or Indian asset
            let isIndian = (isin?.starts(with: "IN") == true) ||
                           name.lowercased().contains("direct") ||
                           name.lowercased().contains("nifty") ||
                           name.lowercased().contains("sensex")

            let jurisdiction: CountryJurisdiction = isIndian ? .india : .unitedStates
            let currency: CurrencyCode = isIndian ? .inr : .usd
            let category: InstrumentCategory = isIndian ?
                ((isin?.starts(with: "INF") == true || name.lowercased().contains("fund")) ? .inMutualFundDirect : .inDirectEquity) :
                .usStockOrETF

            let identifier = !symbol.isEmpty ? symbol : (!name.isEmpty ? name : (isin ?? "UNKNOWN"))

            let parsed = ParsedHolding(
                symbolOrIdentifier: identifier,
                name: !name.isEmpty ? name : identifier,
                isin: isin,
                quantity: quantity,
                averageCostBasisNative: avgCost,
                currentPriceNative: currentPrice,
                nativeCurrency: currency,
                jurisdiction: jurisdiction,
                category: category,
                liquidityTier: .standardT3
            )
            holdings.append(parsed)
        }

        // Group into Indian vs US account if mixed
        let indianHoldings = holdings.filter { $0.jurisdiction == .india }
        let usHoldings = holdings.filter { $0.jurisdiction == .unitedStates }

        var accounts: [ParsedAccount] = []
        if !indianHoldings.isEmpty {
            accounts.append(ParsedAccount(
                name: "\(accountName) (India)",
                institution: "INDmoney",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .inMutualFundDirect,
                liquidityTier: .standardT3,
                holdings: indianHoldings
            ))
        }
        if !usHoldings.isEmpty {
            accounts.append(ParsedAccount(
                name: "\(accountName) (US Stocks)",
                institution: "INDmoney / DriveWealth",
                jurisdiction: .unitedStates,
                nativeCurrency: .usd,
                primaryCategory: .usStockOrETF,
                liquidityTier: .standardT3,
                holdings: usHoldings
            ))
        }

        return StatementParseResult(
            fileName: "INDmoney_Holdings.csv",
            format: .indMoneyCSV,
            accounts: accounts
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
