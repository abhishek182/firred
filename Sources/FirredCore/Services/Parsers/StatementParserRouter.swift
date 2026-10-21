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
    public func parseFile(at url: URL, password: String? = nil) throws -> StatementParseResult {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            let extractedText = try camsParser.extractTextFromPDF(fileURL: url, password: password)
            return try camsParser.parseText(extractedText, fileName: url.lastPathComponent)
        } else if ext == "csv" || ext == "txt" {
            let data = try Data(contentsOf: url)
            guard let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                throw StatementParseError.unreadableFile("Could not decode CSV text from \(url.lastPathComponent)")
            }
            return try parseCSVContent(content, fileName: url.lastPathComponent)
        } else {
            throw StatementParseError.unsupportedFormat("Unrecognized file extension .\(ext). Please provide a PDF or CSV file.")
        }
    }

    /// Sniffs the CSV content headers and routes to the matching brokerage parser.
    public func parseCSVContent(_ text: String, fileName: String = "holdings.csv") throws -> StatementParseResult {
        if zerodhaParser.canParse(csvText: text) {
            var result = try zerodhaParser.parse(csvText: text)
            result.fileName = fileName
            return result
        }

        if schwabParser.canParse(csvText: text) {
            var result = try schwabParser.parse(csvText: text)
            result.fileName = fileName
            return result
        }

        if merrillParser.canParse(csvText: text) {
            var result = try merrillParser.parse(csvText: text)
            result.fileName = fileName
            return result
        }

        if indMoneyParser.canParse(csvText: text) {
            var result = try indMoneyParser.parse(csvText: text)
            result.fileName = fileName
            return result
        }

        // Generic fallback parser if no specific broker header matched
        return try parseGenericCSV(text, fileName: fileName)
    }

    private func parseGenericCSV(_ text: String, fileName: String) throws -> StatementParseResult {
        let lines = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else {
            throw StatementParseError.invalidHeader("File has insufficient rows for parsing.")
        }

        let headerRow = lines[0].components(separatedBy: ",").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces)).lowercased() }
        var colMap: [String: Int] = [:]
        for (i, h) in headerRow.enumerated() {
            colMap[h] = i
        }

        let symbolIdx = colMap["symbol"] ?? colMap["ticker"] ?? colMap["instrument"] ?? colMap["code"]
        let nameIdx = colMap["name"] ?? colMap["description"] ?? symbolIdx
        let qtyIdx = colMap["quantity"] ?? colMap["qty"] ?? colMap["shares"] ?? colMap["units"]
        let priceIdx = colMap["price"] ?? colMap["current price"] ?? colMap["nav"] ?? colMap["last price"]
        let costIdx = colMap["cost"] ?? colMap["cost basis"] ?? colMap["average price"] ?? colMap["avg price"]

        guard let sIdx = symbolIdx, let qIdx = qtyIdx else {
            throw StatementParseError.invalidHeader("Could not recognize CSV columns. Expected at least Symbol/Ticker and Quantity/Shares.")
        }

        var holdings: [ParsedHolding] = []
        for line in lines.dropFirst() {
            let cols = line.components(separatedBy: ",").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"").union(.whitespaces)) }
            guard cols.count > max(sIdx, qIdx) else { continue }

            let symbol = cols[sIdx]
            guard !symbol.isEmpty else { continue }
            let name = (nameIdx != nil && cols.count > nameIdx!) ? cols[nameIdx!] : symbol

            let qty = Decimal(string: cols[qIdx].replacingOccurrences(of: ",", with: "")) ?? Decimal.zero
            guard qty > 0 else { continue }

            let price = (priceIdx != nil && cols.count > priceIdx!) ? (Decimal(string: cols[priceIdx!].replacingOccurrences(of: ",", with: "")) ?? Decimal.zero) : Decimal.zero
            let cost = (costIdx != nil && cols.count > costIdx!) ? (Decimal(string: cols[costIdx!].replacingOccurrences(of: ",", with: "")) ?? price) : price

            holdings.append(ParsedHolding(
                symbolOrIdentifier: symbol,
                name: name,
                quantity: qty,
                averageCostBasisNative: cost,
                currentPriceNative: price,
                nativeCurrency: .usd,
                jurisdiction: .unitedStates,
                category: .usStockOrETF,
                liquidityTier: .standardT3
            ))
        }

        let account = ParsedAccount(
            name: "Imported Holdings",
            institution: "Generic Broker",
            jurisdiction: .unitedStates,
            nativeCurrency: .usd,
            primaryCategory: .usStockOrETF,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: fileName,
            format: .genericCSV,
            accounts: [account]
        )
    }
}
