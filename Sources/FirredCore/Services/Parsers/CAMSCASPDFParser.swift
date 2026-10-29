import Foundation
#if canImport(PDFKit)
import PDFKit
#endif

/// Parser for Indian Consolidated Account Statement (CAS) PDFs from CAMS and KFintech.
public struct CAMSCASPDFParser: Sendable {
    public init() {}

    /// Extracts text from a CAS PDF file URL, supporting password decryption (e.g. PAN).
    public func extractTextFromPDF(fileURL: URL, password: String? = nil) throws -> String {
        #if canImport(PDFKit)
        guard let doc = PDFDocument(url: fileURL) else {
            throw StatementParseError.unreadableFile("Could not initialize PDF from \(fileURL.lastPathComponent)")
        }

        if doc.isEncrypted {
            guard let password = password, !password.isEmpty else {
                throw StatementParseError.passwordProtected("The CAS PDF is encrypted. Please enter your PAN or PDF password.")
            }
            let success = doc.unlock(withPassword: password)
            if !success {
                throw StatementParseError.invalidPassword("Failed to decrypt the CAS PDF. Verify your PAN/password.")
            }
        }

        var fullText = ""
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i), let pageContent = page.string {
                fullText.append(pageContent)
                fullText.append("\n")
            }
        }
        return fullText
        #else
        throw StatementParseError.unsupportedFormat("PDFKit is unavailable on this platform.")
        #endif
    }

    /// Parses text extracted from a CAMS or KFintech CAS statement into accounts and holdings.
    public func parseText(_ text: String, fileName: String = "CAMS_CAS.pdf") throws -> StatementParseResult {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw StatementParseError.emptyContent
        }

        var holdings: [ParsedHolding] = []
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }

        var currentFolio: String?
        var currentScheme: String?
        var currentISIN: String?
        var currentUnits: Decimal?
        var currentNAV: Decimal?
        var currentCost: Decimal?
        var currentMarketVal: Decimal?

        func flushCurrentHolding() {
            guard let scheme = currentScheme, !scheme.isEmpty,
                  let units = currentUnits, units > 0 else {
                return
            }

            let nav = currentNAV ?? (currentMarketVal != nil ? (currentMarketVal! / units) : Decimal.zero)
            let avgCost = (currentCost != nil && units > 0) ? (currentCost! / units) : nav

            // Classify fund type (Liquid/Overnight -> Tier 0, Equity/Hybrid/Debt -> Tier 1)
            let lowerScheme = scheme.lowercased()
            let isLiquid = lowerScheme.contains("liquid") || lowerScheme.contains("overnight") || lowerScheme.contains("money manager")
            let tier: LiquidityTier = isLiquid ? .instant : .standardT3

            let identifier = currentISIN ?? scheme

            let holding = ParsedHolding(
                symbolOrIdentifier: identifier,
                name: scheme,
                isin: currentISIN,
                folioNumber: currentFolio,
                quantity: units,
                averageCostBasisNative: avgCost,
                currentPriceNative: nav,
                nativeCurrency: .inr,
                jurisdiction: .india,
                category: .inMutualFundDirect,
                liquidityTier: tier
            )
            holdings.append(holding)

            // Reset current fund fields
            currentScheme = nil
            currentISIN = nil
            currentUnits = nil
            currentNAV = nil
            currentCost = nil
            currentMarketVal = nil
        }

        for line in lines {
            let lower = line.lowercased()

            // Detect Folio Number
            if lower.contains("folio no") || lower.contains("folio no.") || lower.contains("folio:") {
                let parts = line.components(separatedBy: ":")
                if parts.count > 1 {
                    let folioStr = parts[1].trimmingCharacters(in: .whitespaces)
                    let cleanFolio = folioStr.components(separatedBy: " ").first ?? folioStr
                    if !cleanFolio.isEmpty {
                        currentFolio = cleanFolio
                    }
                }
            }

            // Detect ISIN (Indian ISIN format: INF followed by 9 alphanumeric chars, e.g. INF846K01EW2)
            if let isinRange = line.range(of: #"INF[A-Z0-9]{9}"#, options: .regularExpression) {
                currentISIN = String(line[isinRange])
            }

            // Detect Scheme Name (usually contains "Fund", "Direct", "Growth", "Index", etc.)
            if (line.contains(" - ") || line.contains(" Plan") || line.contains(" Fund") || line.contains(" Direct")) &&
               !lower.contains("closing unit balance") && !lower.contains("total") && !lower.contains("registrar") {
                if currentScheme != nil && currentUnits != nil {
                    flushCurrentHolding()
                }
                currentScheme = line
            }

            // Detect Closing Units
            if lower.contains("closing unit balance") || lower.contains("unit balance:") || lower.contains("units:") {
                let parts = line.components(separatedBy: ":")
                if parts.count > 1 {
                    let rawNum = cleanNumber(parts[1])
                    if let u = Decimal(string: rawNum) {
                        currentUnits = u
                    }
                }
            }

            // Detect NAV
            if lower.contains("nav on") || lower.contains("nav:") {
                let parts = line.components(separatedBy: ":")
                if parts.count > 1 {
                    let rawNav = cleanNumber(parts[1])
                    if let n = Decimal(string: rawNav) {
                        currentNAV = n
                    }
                }
            }

            // Detect Valuation / Market Value
            if lower.contains("valuation on") || lower.contains("market value") {
                let parts = line.components(separatedBy: ":")
                if parts.count > 1 {
                    let rawVal = cleanNumber(parts[1])
                    if let mv = Decimal(string: rawVal) {
                        currentMarketVal = mv
                    }
                }
            }

            // Detect Cost Value
            if lower.contains("cost value") || lower.contains("invested value") {
                let parts = line.components(separatedBy: ":")
                if parts.count > 1 {
                    let rawCost = cleanNumber(parts[1])
                    if let cv = Decimal(string: rawCost) {
                        currentCost = cv
                    }
                }
            }
        }

        // Flush any trailing holding
        flushCurrentHolding()

        let account = ParsedAccount(
            name: "CAMS / KFintech Mutual Funds",
            institution: "CAMS & KFintech RTA",
            jurisdiction: .india,
            nativeCurrency: .inr,
            primaryCategory: .inMutualFundDirect,
            liquidityTier: .standardT3,
            holdings: holdings
        )

        return StatementParseResult(
            fileName: fileName,
            format: .camsCASPDF,
            accounts: holdings.isEmpty ? [] : [account],
            warnings: holdings.isEmpty ? ["No mutual fund units could be detected in the provided CAS text."] : []
        )
    }

    private func cleanNumber(_ raw: String) -> String {
        var str = raw.replacingOccurrences(of: ",", with: "")
                     .replacingOccurrences(of: "INR", with: "")
                     .replacingOccurrences(of: "₹", with: "")
                     .replacingOccurrences(of: "$", with: "")
                     .trimmingCharacters(in: .whitespaces)

        // If trailing text exists after number, take first word
        if let firstWord = str.components(separatedBy: " ").first {
            str = firstWord
        }
        return str
    }
}
