import Foundation

/// Unified router that inspects statement files and routes them to the appropriate specialized parser.
public struct StatementParserRouter: Sendable {
    private let camsParser: CAMSCASPDFParser
    private let indMoneyPDFParser: INDmoneyPDFParser
    private let zerodhaParser: ZerodhaCSVParser
    private let indMoneyParser: INDmoneyCSVParser
    private let schwabParser: CharlesSchwabCSVParser
    private let merrillParser: MerrillLynchCSVParser

    public init(
        camsParser: CAMSCASPDFParser = CAMSCASPDFParser(),
        indMoneyPDFParser: INDmoneyPDFParser = INDmoneyPDFParser(),
        zerodhaParser: ZerodhaCSVParser = ZerodhaCSVParser(),
        indMoneyParser: INDmoneyCSVParser = INDmoneyCSVParser(),
        schwabParser: CharlesSchwabCSVParser = CharlesSchwabCSVParser(),
        merrillParser: MerrillLynchCSVParser = MerrillLynchCSVParser()
    ) {
        self.camsParser = camsParser
        self.indMoneyPDFParser = indMoneyPDFParser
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
            if indMoneyPDFParser.canParse(text: extractedText) {
                return try indMoneyPDFParser.parse(text: extractedText, fileName: url.lastPathComponent)
            }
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

        // Search the first 25 rows to identify the actual table header row
        var headerIndex = 0
        var colMap: [String: Int] = [:]
        var foundHeader = false

        for (rowIdx, row) in rows.prefix(25).enumerated() {
            let mapped = row.map {
                $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespacesAndNewlines)).lowercased()
            }
            var testMap: [String: Int] = [:]
            for (i, h) in mapped.enumerated() {
                testMap[h] = i
            }

            let hasSymbol = testMap["symbol"] != nil || testMap["ticker"] != nil || testMap["instrument"] != nil ||
                            testMap["code"] != nil || testMap["isin"] != nil || testMap["scheme name"] != nil ||
                            testMap["scheme"] != nil || testMap["fund name"] != nil || testMap["name"] != nil ||
                            testMap["company name"] != nil || testMap["security name"] != nil
            let hasQty = testMap["quantity"] != nil || testMap["qty"] != nil || testMap["qty."] != nil ||
                         testMap["shares"] != nil || testMap["units"] != nil

            if hasSymbol && hasQty {
                headerIndex = rowIdx
                colMap = testMap
                foundHeader = true
                break
            }
        }

        guard foundHeader else {
            throw StatementParseError.invalidHeader("Could not recognize table columns. Expected at least Symbol/Ticker/Name and Quantity/Shares/Units.")
        }

        let symbolIdx = colMap["symbol"] ?? colMap["ticker"] ?? colMap["instrument"] ?? colMap["code"] ??
                        colMap["isin"] ?? colMap["scheme name"] ?? colMap["scheme"] ?? colMap["fund name"] ?? colMap["name"]
        let nameIdx = colMap["name"] ?? colMap["description"] ?? colMap["scheme name"] ?? colMap["scheme"] ??
                      colMap["fund name"] ?? colMap["company name"] ?? colMap["security name"] ?? symbolIdx
        let isinIdx = colMap["isin"]
        let folioIdx = colMap["folio no."] ?? colMap["folio no"] ?? colMap["folio"]
        let qtyIdx = colMap["quantity"] ?? colMap["qty"] ?? colMap["qty."] ?? colMap["shares"] ?? colMap["units"]
        let priceIdx = colMap["price"] ?? colMap["current price"] ?? colMap["nav"] ?? colMap["last price"] ??
                       colMap["close price"] ?? colMap["ltp"]
        let costIdx = colMap["cost"] ?? colMap["cost basis"] ?? colMap["average price"] ?? colMap["avg price"] ??
                      colMap["avg. price"] ?? colMap["avg. cost"] ?? colMap["cost per share"]
        let curValIdx = colMap["current value"] ?? colMap["cur. val"] ?? colMap["market value"] ?? colMap["present value"]
        let totalCostIdx = colMap["total cost"] ?? colMap["invested"] ?? colMap["invested value"] ?? colMap["invested amount"]
        let currIdx = colMap["currency"] ?? colMap["curr"] ?? colMap["denomination"]

        guard let sIdx = symbolIdx, let qIdx = qtyIdx else {
            throw StatementParseError.invalidHeader("Could not recognize table columns. Expected at least Symbol/Ticker and Quantity/Shares.")
        }

        let defaultCurrency = activeCurrencies.first ?? .usd

        var holdings: [ParsedHolding] = []
        for cols in rows.dropFirst(headerIndex + 1) {
            guard cols.count > qIdx else { continue }

            var symbol = (sIdx < cols.count)
                ? cols[sIdx].trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespacesAndNewlines))
                : ""
            let name = (nameIdx != nil && cols.count > nameIdx!)
                ? cols[nameIdx!].trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespacesAndNewlines))
                : symbol

            if symbol.isEmpty {
                symbol = name
            }
            guard !symbol.isEmpty else { continue }

            let qtyStr = cols[qIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
            let qty = Decimal(string: qtyStr) ?? Decimal.zero
            guard qty > 0 else { continue }

            var price: Decimal = Decimal.zero
            if let pIdx = priceIdx, cols.count > pIdx {
                let pStr = cols[pIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                price = Decimal(string: pStr) ?? Decimal.zero
            }
            if price == Decimal.zero, let cvIdx = curValIdx, cols.count > cvIdx {
                let cvStr = cols[cvIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                if let curVal = Decimal(string: cvStr), curVal > 0 {
                    price = curVal / qty
                }
            }

            var cost: Decimal = price
            if let cIdx = costIdx, cols.count > cIdx {
                let cStr = cols[cIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                cost = Decimal(string: cStr) ?? price
            }
            if (cost == Decimal.zero || cost == price), let tcIdx = totalCostIdx, cols.count > tcIdx {
                let tcStr = cols[tcIdx].replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
                if let totalCost = Decimal(string: tcStr), totalCost > 0 {
                    cost = totalCost / qty
                }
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
                if symbol.uppercased().hasPrefix("INF") || symbol.uppercased().hasPrefix("INE") ||
                   symbol.hasSuffix(".NS") || symbol.hasSuffix(".BO") ||
                   name.lowercased().contains("direct") || name.lowercased().contains("nifty") {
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
                let isSGB = lowerName.contains("sgb") || lowerName.contains("sovereign gold")
                let isGold = lowerName.contains("gold") || isSGB
                if isSGB {
                    category = .inSGB
                } else if isGold {
                    category = .preciousMetals
                } else if lowerName.contains("fund") || lowerName.contains("growth") || lowerName.contains("direct") || symbol.count == 6 {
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

            let isin = (isinIdx != nil && cols.count > isinIdx!)
                ? cols[isinIdx!].trimmingCharacters(in: .whitespacesAndNewlines)
                : nil
            let folio = (folioIdx != nil && cols.count > folioIdx!)
                ? cols[folioIdx!].trimmingCharacters(in: .whitespacesAndNewlines)
                : nil

            holdings.append(ParsedHolding(
                symbolOrIdentifier: symbol,
                name: name,
                isin: isin,
                folioNumber: folio,
                quantity: qty,
                averageCostBasisNative: cost,
                currentPriceNative: price,
                nativeCurrency: holdingCurrency,
                jurisdiction: jurisdiction,
                category: category,
                liquidityTier: .standardT3
            ))
        }

        // Sniff institution from metadata or rows
        var institution = "Generic Broker"
        let fullSnippet = rows.prefix(headerIndex).flatMap { $0 }.joined(separator: " ")
        if fullSnippet.localizedCaseInsensitiveContains("groww") {
            institution = "Groww"
        } else if fullSnippet.localizedCaseInsensitiveContains("cams") {
            institution = "CAMS"
        } else if fullSnippet.localizedCaseInsensitiveContains("kfintech") {
            institution = "KFintech"
        } else if fullSnippet.localizedCaseInsensitiveContains("zerodha") {
            institution = "Zerodha"
        } else if fullSnippet.localizedCaseInsensitiveContains("indmoney") {
            institution = "INDmoney"
        } else if fileName.localizedCaseInsensitiveContains("google") {
            institution = "Google Finance"
        }

        let accountCurrency = holdings.first?.nativeCurrency ?? defaultCurrency
        let accountJurisdiction = holdings.first?.jurisdiction ?? (accountCurrency == .inr ? .india : .unitedStates)
        let accountCategory = holdings.first?.category ?? .other

        let account = ParsedAccount(
            name: "\(institution) Portfolio",
            institution: institution,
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
            } else if ch.isNewline && !inQuotes {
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
