import Foundation

/// Parser for INDmoney / INDSTOCKS Depository Participant holding statement PDFs.
public struct INDmoneyPDFParser: Sendable {
    public init() {}

    public func canParse(text: String) -> Bool {
        let lower = text.lowercased()
        let hasDepository = lower.contains("depository holding statement")
        let hasIND = lower.contains("indstocks") || lower.contains("indmoney") || lower.contains("ind money")
        return hasDepository && hasIND
    }

    public func parse(text: String, fileName: String = "INDmoney_Statement.pdf") throws -> StatementParseResult {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw StatementParseError.emptyContent
        }

        // 1. Extract ISIN mapping: "1 INE542W01025 2 INE00WC01027 ..."
        var isinMap: [Int: String] = [:]
        let isinPattern = try? NSRegularExpression(pattern: #"(\d+)\s+([A-Z]{3}[A-Z0-9]{9})"#, options: [])
        if let pattern = isinPattern {
            let nsText = text as NSString
            let matches = pattern.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length))
            for m in matches {
                if m.numberOfRanges >= 3 {
                    let idxStr = nsText.substring(with: m.range(at: 1))
                    let isinStr = nsText.substring(with: m.range(at: 2))
                    if let idx = Int(idxStr) {
                        isinMap[idx] = isinStr
                    }
                }
            }
        }

        // 2. Extract Client / BO ID
        var accountName = "INDmoney Demat"
        if let boIdMatch = text.range(of: #"\d{16}"#, options: .regularExpression) {
            accountName = "INDmoney Demat (\(text[boIdMatch]))"
        }

        // 3. Locate holding table section
        // Starts after "Company Name Free Bal" or "Holding as on"
        guard let tableHeaderRange = text.range(of: "Company Name Free Bal") ?? text.range(of: "Company Name") else {
            throw StatementParseError.invalidHeader("Could not locate holding table in INDmoney PDF.")
        }

        let tableText = String(text[tableHeaderRange.lowerBound...])
        let lines = tableText.components(separatedBy: .newlines)

        var holdings: [ParsedHolding] = []
        var holdingIndex = 1

        // Regex for the numeric tail of a row: <FreeBal> <TotQty> <Rate> <Value>
        // Example: "62.000 62.000 329.28 20415.36" or "10.000 10.000 13821.70 138217.00"
        let rowPattern = try? NSRegularExpression(
            pattern: #"^(.*?)\s+([\d,]+\.?\d*)\s+([\d,]+\.?\d*)\s+([\d,]+\.?\d*)\s+([\d,]+\.?\d*)\s*$"#,
            options: []
        )

        var accumulatedName = ""

        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.lowercased().hasPrefix("bal") || trimmed.lowercased().hasPrefix("demat") {
                continue
            }
            if trimmed.lowercased().hasPrefix("total") || trimmed.contains("Rights and Obligations") {
                break
            }

            let fullLine = accumulatedName.isEmpty ? trimmed : "\(accumulatedName) \(trimmed)"

            if let pattern = rowPattern {
                let nsLine = fullLine as NSString
                let matches = pattern.matches(in: fullLine, options: [], range: NSRange(location: 0, length: nsLine.length))

                if let match = matches.first, match.numberOfRanges >= 6 {
                    var rawName = nsLine.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespaces)
                    // Remove soft hyphens or line-break hyphens
                    rawName = rawName.replacingOccurrences(of: "-\n", with: "")
                        .replacingOccurrences(of: "- ", with: "")
                        .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)

                    // Clean up "#FORMERLY..." suffixes for cleaner display
                    let displayName: String
                    if let hashIdx = rawName.firstIndex(of: "#") {
                        displayName = String(rawName[..<hashIdx]).trimmingCharacters(in: .whitespaces)
                    } else {
                        displayName = rawName
                    }

                    let totQtyStr = nsLine.substring(with: match.range(at: 3)).replacingOccurrences(of: ",", with: "")
                    let rateStr = nsLine.substring(with: match.range(at: 4)).replacingOccurrences(of: ",", with: "")
                    let valueStr = nsLine.substring(with: match.range(at: 5)).replacingOccurrences(of: ",", with: "")

                    let qty = Decimal(string: totQtyStr) ?? Decimal.zero
                    let rate = Decimal(string: rateStr) ?? Decimal.zero
                    let reportedVal = Decimal(string: valueStr) ?? Decimal.zero
                    let price = rate > 0 ? rate : (qty > 0 ? reportedVal / qty : Decimal.zero)

                    let isin = isinMap[holdingIndex]
                    holdingIndex += 1

                    // Classification
                    let lowerName = rawName.lowercased()
                    let isMF = (isin?.hasPrefix("INF") == true) || lowerName.contains("mf-") || lowerName.contains("mutual fund")
                    let isGold = lowerName.contains("gold") || lowerName.contains("sgb")
                    let isGovt = lowerName.contains("govt") || lowerName.contains("gsec")

                    let category: InstrumentCategory
                    if isGold {
                        category = lowerName.contains("sgb") ? .inSGB : .preciousMetals
                    } else if isGovt {
                        category = .inFixedDeposit
                    } else if isMF {
                        category = .inMutualFundDirect
                    } else {
                        category = .inDirectEquity
                    }

                    if qty > 0 {
                        let holding = ParsedHolding(
                            symbolOrIdentifier: isin ?? displayName,
                            name: displayName,
                            isin: isin,
                            quantity: qty,
                            averageCostBasisNative: price,
                            currentPriceNative: price,
                            nativeCurrency: .inr,
                            jurisdiction: .india,
                            category: category,
                            liquidityTier: .standardT3
                        )
                        holdings.append(holding)
                    }

                    accumulatedName = ""
                    continue
                }
            }

            // If line doesn't match the numeric tail, it's a multi-line company name
            if !trimmed.hasPrefix("120955") && !trimmed.contains("DP Statement") {
                accumulatedName = fullLine
            }
        }

        let account = ParsedAccount(
            name: accountName,
            institution: "INDmoney / INDSTOCKS",
            jurisdiction: .india,
            nativeCurrency: .inr,
            primaryCategory: .inDirectEquity,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: fileName,
            format: .indMoneyPDF,
            accounts: [account]
        )
    }
}
