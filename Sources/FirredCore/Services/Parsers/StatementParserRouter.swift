import Foundation

/// Unified router that inspects statement files and routes them to the appropriate specialized parser.
public struct StatementParserRouter: Sendable {
    private let camsParser: CAMSCASPDFParser
    private let zerodhaParser: ZerodhaCSVParser
    private let indMoneyParser: INDmoneyCSVParser
    private let schwabParser: CharlesSchwabCSVParser
    private let merrillParser: MerrillLynchCSVParser

    public init(
        camsParser: CAMSCASPDFParser = CAMSCASPDFParser(),
        zerodhaParser: ZerodhaCSVParser = ZerodhaCSVParser(),
        indMoneyParser: INDmoneyCSVParser = INDmoneyCSVParser(),
        schwabParser: CharlesSchwabCSVParser = CharlesSchwabCSVParser(),
        merrillParser: MerrillLynchCSVParser = MerrillLynchCSVParser()
    ) {
        self.camsParser = camsParser
        self.zerodhaParser = zerodhaParser
        self.indMoneyParser = indMoneyParser
        self.schwabParser = schwabParser
        self.merrillParser = merrillParser
    }

    /// Parses a file at the given URL, supporting optional password for encrypted PDFs.
    public func parseFile(
        at url: URL,
        password: String? = nil,
        activeCurrencies: [CurrencyCode] = [.inr, .usd]
    ) throws -> StatementParseResult {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            let extractedText = try camsParser.extractTextFromPDF(fileURL: url, password: password)
            return try camsParser.parseText(extractedText, fileName: url.lastPathComponent)
        } else if ext == "csv" || ext == "txt" {
            let data = try Data(contentsOf: url)
            guard let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                throw StatementParseError.unreadableFile("Could not decode CSV text from \(url.lastPathComponent)")
            }
            return try parseCSVContent(content, fileName: url.lastPathComponent, activeCurrencies: activeCurrencies)
        } else if ext == "xlsx" {
            let rows = try XLSXParser.parseFirstSheet(at: url)
            var result = try parseCSVLikeRows(rows, fileName: url.lastPathComponent, activeCurrencies: activeCurrencies)
            if result.format == .genericCSV {
                result.format = .xlsxWorkbook
            }
            return result
        } else {
            throw StatementParseError.unsupportedFormat("Unrecognized file extension .\(ext). Please provide a PDF, CSV, XLSX, or TXT file.")
        }
    }

    /// Sniffs the CSV content headers and routes to the matching brokerage parser or generic fallback.
    public func parseCSVContent(
        _ text: String,
        fileName: String = "holdings.csv",
        activeCurrencies: [CurrencyCode] = [.inr, .usd]
    ) throws -> StatementParseResult {
        let rows = parseCSVTextToRows(text)
        return try parseCSVLikeRows(rows, fileName: fileName, activeCurrencies: activeCurrencies)
    }

    /// Parses tabular rows (sniffing broker signatures or generic column headers).
    public func parseCSVLikeRows(
        _ rows: [[String]],
        fileName: String = "holdings.csv",
        activeCurrencies: [CurrencyCode] = [.inr, .usd]
    ) throws -> StatementParseResult {
        guard !rows.isEmpty else {
            throw StatementParseError.emptyContent
        }

        let csvText = rowsToCSVText(rows)

        if zerodhaParser.canParse(csvText: csvText) {
            var result = try zerodhaParser.parse(csvText: csvText)
            result.fileName = fileName
            return result
        }

        if schwabParser.canParse(csvText: csvText) {
            var result = try schwabParser.parse(csvText: csvText)
            result.fileName = fileName
            return result
        }

        if merrillParser.canParse(csvText: csvText) {
            var result = try merrillParser.parse(csvText: csvText)
            result.fileName = fileName
            return result
        }

        if indMoneyParser.canParse(csvText: csvText) {
            var result = try indMoneyParser.parse(csvText: csvText)
            result.fileName = fileName
            return result
        }

        // Generic fallback parser
        return try parseGenericRows(rows, fileName: fileName, activeCurrencies: activeCurrencies)
    }

    private func parseGenericRows(
        _ rows: [[String]],
        fileName: String,
        activeCurrencies: [CurrencyCode]
    ) throws -> StatementParseResult {
        guard rows.count > 1 else {
            throw StatementParseError.invalidHeader("File has insufficient rows for parsing.")
        }

        let headerRow = rows[0].map {
            $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces)).lowercased()
        }

        var colMap: [String: Int] = [:]
        for (i, h) in headerRow.enumerated() {
            colMap[h] = i
        }

        let symbolIdx = colMap["symbol"] ?? colMap["ticker"] ?? colMap["instrument"] ?? colMap["code"]
        let nameIdx = colMap["name"] ?? colMap["description"] ?? symbolIdx
        let qtyIdx = colMap["quantity"] ?? colMap["qty"] ?? colMap["shares"] ?? colMap["units"]
        let priceIdx = colMap["price"] ?? colMap["current price"] ?? colMap["nav"] ?? colMap["last price"] ?? colMap["close price"]
        let costIdx = colMap["cost"] ?? colMap["cost basis"] ?? colMap["average price"] ?? colMap["avg price"]
        let currIdx = colMap["currency"] ?? colMap["curr"] ?? colMap["denomination"]

        guard let sIdx = symbolIdx, let qIdx = qtyIdx else {
            throw StatementParseError.invalidHeader("Could not recognize table columns. Expected at least Symbol/Ticker and Quantity/Shares.")
        }

        let defaultCurrency = activeCurrencies.first ?? .usd

        var holdings: [ParsedHolding] = []
        for cols in rows.dropFirst() {
            guard cols.count > max(sIdx, qIdx) else { continue }

            let symbol = cols[sIdx].trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces))
            guard !symbol.isEmpty else { continue }
            let name = (nameIdx != nil && cols.count > nameIdx!)
                ? cols[nameIdx!].trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces))
                : symbol

            let qtyStr = cols[qIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
            let qty = Decimal(string: qtyStr) ?? Decimal.zero
            guard qty > 0 else { continue }

            let price: Decimal
            if let pIdx = priceIdx, cols.count > pIdx {
                let pStr = cols[pIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                price = Decimal(string: pStr) ?? Decimal.zero
            } else {
                price = Decimal.zero
            }

            let cost: Decimal
            if let cIdx = costIdx, cols.count > cIdx {
                let cStr = cols[cIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                cost = Decimal(string: cStr) ?? price
            } else {
                cost = price
            }

            // Currency & Jurisdiction Inference
            var holdingCurrency = defaultCurrency
            if let cIdx = currIdx, cols.count > cIdx {
                let cStr = cols[cIdx].trimmingCharacters(in: .whitespaces).uppercased()
                if let matched = CurrencyCode(rawValue: cStr) {
                    holdingCurrency = matched
                }
            } else {
                // Infer from symbol or active currencies
                if symbol.uppercased().hasPrefix("INF") || symbol.uppercased().hasPrefix("INE") || symbol.hasSuffix(".NS") || symbol.hasSuffix(".BO") {
                    holdingCurrency = .inr
                } else if CharacterSet.decimalDigits.isSuperset(of: CharacterSet(charactersIn: symbol)) && symbol.count == 6 {
                    holdingCurrency = .inr
                }
            }

            let jurisdiction: CountryJurisdiction
            let category: InstrumentCategory

            switch holdingCurrency {
            case .inr:
                jurisdiction = .india
                let lowerName = name.lowercased()
                if lowerName.contains("fund") || lowerName.contains("growth") || lowerName.contains("direct") || symbol.count == 6 {
                    category = .inMutualFundDirect
                } else {
                    category = .inDirectEquity
                }
            case .usd:
                jurisdiction = .unitedStates
                category = .usStockOrETF
            case .eur:
                jurisdiction = .europeanUnion
                category = .ucitsETF
            case .gbp:
                jurisdiction = .unitedKingdom
                category = .ucitsETF
            case .sgd:
                jurisdiction = .singapore
                category = .other
            }

            holdings.append(ParsedHolding(
                symbolOrIdentifier: symbol,
                name: name,
                quantity: qty,
                averageCostBasisNative: cost,
                currentPriceNative: price,
                nativeCurrency: holdingCurrency,
                jurisdiction: jurisdiction,
                category: category,
                liquidityTier: .standardT3
            ))
        }

        let accountCurrency = holdings.first?.nativeCurrency ?? defaultCurrency
        let accountJurisdiction = holdings.first?.jurisdiction ?? (accountCurrency == .inr ? .india : .unitedStates)
        let accountCategory = holdings.first?.category ?? .other

        let account = ParsedAccount(
            name: "Imported Holdings",
            institution: "Generic Broker",
            jurisdiction: accountJurisdiction,
            nativeCurrency: accountCurrency,
            primaryCategory: accountCategory,
            liquidityTier: .standardT3,
            confidence: 1.0,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: fileName,
            format: .genericCSV,
            accounts: [account]
        )
    }

    // MARK: - CSV Parsing & Serialization Helpers

    private func parseCSVTextToRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false

        let chars = Array(text)
        var i = 0

        while i < chars.count {
            let ch = chars[i]

            if ch == "\"" {
                if inQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                    currentField.append("\"")
                    i += 1
                } else {
                    inQuotes.toggle()
                }
            } else if ch == "," && !inQuotes {
                currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                currentField = ""
            } else if (ch == "\n" || ch == "\r") && !inQuotes {
                if ch == "\r" && i + 1 < chars.count && chars[i + 1] == "\n" {
                    i += 1
                }
                currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                currentField = ""
                if currentRow.contains(where: { !$0.isEmpty }) {
                    rows.append(currentRow)
                }
                currentRow = []
            } else {
                currentField.append(ch)
            }
            i += 1
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
            if currentRow.contains(where: { !$0.isEmpty }) {
                rows.append(currentRow)
            }
        }

        return rows
    }

    private func rowsToCSVText(_ rows: [[String]]) -> String {
        rows.map { row in
            row.map { col in
                if col.contains(",") || col.contains("\"") || col.contains("\n") {
                    return "\"\(col.replacingOccurrences(of: "\"", with: "\"\""))\""
                }
                return col
            }.joined(separator: ",")
        }.joined(separator: "\n")
    }
}
