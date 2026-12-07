import Foundation
import FirredCore

@main
struct FirredCLIMain {
    static func main() async {
        print("================================================================================")
        print("               Firred Statement Ingestion & AI Pipeline Test                    ")
        print("================================================================================")

        var args = Array(CommandLine.arguments.dropFirst())
        if args.first == "--bank" {
            args.removeFirst()
            runBankStatements(paths: args)
            return
        }
        let targetPaths: [String]

        if !args.isEmpty {
            targetPaths = args
        } else {
            // Default to all real sample files
            targetPaths = [
                "samples/holdings.csv",
                "samples/google_finance_holdings.csv",
                "samples/Mutual_Funds_8092203968_07-11-2026_07-11-2026.xlsx",
                "samples/Indmoney-HoldingsReport-KYWEQNPMPY-01-11-2026.pdf"
            ]
        }

        let router = StatementParserRouter()
        let activeCurrencies: [CurrencyCode] = [.inr, .usd]

        for path in targetPaths {
            let url = URL(fileURLWithPath: path)
            print("\n--------------------------------------------------------------------------------")
            print("File: \(url.lastPathComponent)")
            print("Path: \(url.path)")

            guard FileManager.default.fileExists(atPath: url.path) else {
                print("❌ File does not exist.")
                continue
            }

            do {
                let result = try router.parseFile(at: url, activeCurrencies: activeCurrencies)
                print("✓ Format Detected: \(result.format.rawValue)")
                print("✓ Total Accounts: \(result.accounts.count)")
                print("✓ Total Holdings: \(result.totalHoldingCount)")

                for (idx, acc) in result.accounts.enumerated() {
                    print("\n  [Account #\(idx + 1)] \(acc.name) (\(acc.institution)) — Total: \(acc.nativeCurrency.symbol)\(acc.totalBalanceNative)")
                    print("  Holdings count: \(acc.holdings.count)")
                    for h in acc.holdings.prefix(5) {
                        print("    - [\(h.symbolOrIdentifier)] \(h.name) | Qty: \(h.quantity) | Val: \(h.nativeCurrency.symbol)\(h.marketValueNative) | Cat: \(h.category.displayName)")
                    }
                    if acc.holdings.count > 5 {
                        print("    ... and \(acc.holdings.count - 5) more holdings")
                    }
                }
            } catch {
                print("⚠️ Router parsing error: \(error)")
            }
        }

        // Test Gemma Statement Extraction Prompt Builder & JSON Parser
        print("\n================================================================================")
        print("         Gemma AI Extraction Prompt Builder & JSON Parser Verification          ")
        print("================================================================================")

        let sampleSnippet = """
        PARAG PARIKH FLEXI CAP DIRECT PLAN GROWTH, Units: 2500, Current Value: 206250 INR
        HDFC LIQUID FUND - DIRECT PLAN - GROWTH, Units: 1000, Current Value: 4500000 INR
        SOVEREIGN GOLD BOND 2028-29 SERIES I, Units: 100, Current Value: 745000 INR
        VTI VANGUARD TOTAL STOCK MARKET ETF, Shares: 250, Value: 65000 USD
        """

        let contextBuilder = GemmaContextBuilder()
        let prompt = contextBuilder.buildStatementExtractionPrompt(rawText: sampleSnippet, activeCurrencies: activeCurrencies)
        print("✓ Gemma extraction prompt generated successfully (\(prompt.count) characters).")

        let sampleModelOutput = """
        ```json
        {
          "accountName": "Consolidated Test Portfolio",
          "institution": "Multi-Asset",
          "confidence": 0.95,
          "holdings": [
            {
              "symbol": "PPFAS",
              "name": "Parag Parikh Flexi Cap Direct Plan Growth",
              "quantity": 2500.0,
              "value": 206250.0,
              "currency": "INR",
              "suggestedCategory": "IN_MF_DIRECT",
              "confidence": 0.98,
              "sourceRow": "PARAG PARIKH FLEXI CAP DIRECT PLAN GROWTH"
            },
            {
              "symbol": "VTI",
              "name": "Vanguard Total Stock Market ETF",
              "quantity": 250.0,
              "value": 65000.0,
              "currency": "USD",
              "suggestedCategory": "US_EQUITY",
              "confidence": 0.99,
              "sourceRow": "VTI VANGUARD TOTAL STOCK MARKET ETF"
            }
          ]
        }
        ```
        """

        let jsonParser = GemmaStatementJSONParser()
        let extractedAccounts = jsonParser.parse(
            response: sampleModelOutput,
            activeCurrencies: activeCurrencies,
            fallbackJurisdiction: .india
        )

        print("✓ Gemma JSON parser output: \(extractedAccounts.count) account(s), \(extractedAccounts.first?.holdings.count ?? 0) holding(s).")
        if let firstAcc = extractedAccounts.first {
            for h in firstAcc.holdings {
                print("    - [\(h.symbol)] \(h.name) | \(h.currency.symbol)\(h.value) | Bucket: \(h.suggestedCategory.rawValue) (Confidence: \(Int(h.confidence * 100))%)")
            }
        }

        print("\n================================================================================")
        print("✓ Verification completed.")
    }

    /// `FirredCLI --bank [--dump-dir DIR] files...`: heuristic savings-statement parse, balances and reconciliation only.
    static func runBankStatements(paths: [String]) {
        var paths = paths
        var dumpDir: URL?
        if let i = paths.firstIndex(of: "--dump-dir"), i + 1 < paths.count {
            dumpDir = URL(fileURLWithPath: paths[i + 1])
            paths.removeSubrange(i...(i + 1))
        }
        let parser = BankStatementHeuristicParser()
        for path in paths {
            let url = URL(fileURLWithPath: path)
            print("\n--- \(url.lastPathComponent)")
            do {
                let raw = try PDFTextExtractor().extractText(from: url)
                if let dumpDir {
                    try? raw.write(to: dumpDir.appendingPathComponent(url.deletingPathExtension().lastPathComponent + ".txt"), atomically: true, encoding: .utf8)
                }
                let text = BankStatementHeuristicParser.excludingFixedAndTermDepositSections(from: raw)
                let r = parser.parse(text: text, currency: .inr, knownSelfAccountHints: [])
                let debits = r.transactions.filter { $0.direction == .debit }.reduce(Decimal(0)) { $0 + $1.amountNative }
                let credits = r.transactions.filter { $0.direction == .credit }.reduce(Decimal(0)) { $0 + $1.amountNative }
                print("institution: \(r.institution)")
                print("opening: \(r.openingBalanceNative.map { "\($0)" } ?? "nil")  closing: \(r.closingBalanceNative.map { "\($0)" } ?? "nil")")
                print("rows: \(r.transactions.count)  debits: \(debits)  credits: \(credits)")
                print("summary totals: out \(r.statementDebitTotalNative.map { "\($0)" } ?? "n/a")  in \(r.statementCreditTotalNative.map { "\($0)" } ?? "n/a")  → outflow \(r.totalOutflowNative.map { "\($0)" } ?? "n/a")")
                print("reconciliation gap: \(r.reconciliationGap.map { "\($0)" } ?? "n/a")")
            } catch {
                print("error: \(error)")
            }
        }
    }
}
