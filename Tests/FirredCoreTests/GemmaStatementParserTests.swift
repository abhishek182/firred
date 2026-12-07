import XCTest
@testable import FirredCore

final class GemmaStatementParserTests: XCTestCase {

    func testPromptConstruction() {
        let builder = GemmaContextBuilder()
        let sampleRaw = "Zerodha Broking Limited\nINF846K01EW2 100 7820.0"
        let prompt = builder.buildStatementExtractionPrompt(
            rawText: sampleRaw,
            activeCurrencies: [.inr, .usd]
        )

        // Turn markers come from the tokenizer chat template, not the prompt text.
        XCTAssertFalse(prompt.contains("<start_of_turn>"))
        XCTAssertTrue(prompt.contains("US_EQUITY"))
        XCTAssertTrue(prompt.contains("IN_MF_DIRECT"))
        XCTAssertTrue(prompt.contains("IN_SGB"))
        XCTAssertTrue(prompt.contains("COPY ALL NUMBERS"))
        XCTAssertTrue(prompt.contains("INR, USD"))
        XCTAssertFalse(prompt.contains("<end_of_turn>"))
        XCTAssertTrue(prompt.contains("Respond with exactly one JSON object"))
    }

    func testJSONParserCleanPayload() {
        let json = """
        {
          "accountName": "Zerodha Trading",
          "institution": "Zerodha Broking",
          "confidence": 0.95,
          "holdings": [
            {
              "symbol": "INF846K01EW2",
              "name": "Parag Parikh Flexi Cap Direct",
              "quantity": 100.0,
              "value": 7820.50,
              "currency": "INR",
              "suggestedCategory": "IN_MF_DIRECT",
              "confidence": 0.92,
              "sourceRow": "INF846K01EW2 100 7820.50"
            },
            {
              "symbol": "SGBNOV28",
              "name": "Sovereign Gold Bond 2.5%",
              "quantity": 25.0,
              "value": 175000.0,
              "currency": "INR",
              "suggestedCategory": "IN_SGB",
              "confidence": 0.90,
              "sourceRow": "SGBNOV28 25 175000.0"
            }
          ]
        }
        """

        let parser = GemmaStatementJSONParser()
        let accounts = parser.parse(response: json, activeCurrencies: [.inr, .usd])

        XCTAssertEqual(accounts.count, 1)
        let acc = accounts[0]
        XCTAssertEqual(acc.accountName, "Zerodha Trading")
        XCTAssertEqual(acc.institution, "Zerodha Broking")
        XCTAssertEqual(acc.confidence, 0.95)
        XCTAssertEqual(acc.holdings.count, 2)

        let h1 = acc.holdings[0]
        XCTAssertEqual(h1.symbol, "INF846K01EW2")
        XCTAssertEqual(h1.name, "Parag Parikh Flexi Cap Direct")
        XCTAssertEqual(h1.quantity, Decimal(100))
        XCTAssertEqual(h1.value, Decimal(string: "7820.5")!)
        XCTAssertEqual(h1.suggestedCategory, .inMutualFundDirect)
        XCTAssertEqual(h1.currency, .inr)
        XCTAssertEqual(h1.confidence, 0.92)

        let h2 = acc.holdings[1]
        XCTAssertEqual(h2.symbol, "SGBNOV28")
        XCTAssertEqual(h2.suggestedCategory, .inSGB)
        XCTAssertEqual(h2.confidence, 0.90)
    }

    func testJSONParserWithMarkdownFencesAndPreamble() {
        let rawModelOutput = """
        Here is the extracted financial information according to the requested schema:

        ```json
        {
          "accountName": "Charles Schwab Individual",
          "institution": "Charles Schwab",
          "confidence": 0.98,
          "holdings": [
            {
              "symbol": "VTI",
              "name": "Vanguard Total Stock Market ETF",
              "quantity": 250.0,
              "value": 62500.0,
              "currency": "USD",
              "suggestedCategory": "US_EQUITY",
              "confidence": 0.99,
              "sourceRow": "VTI VANGUARD 250 62500"
            },
            {
              "symbol": "TBILL 06/2026",
              "name": "US Treasury Bill",
              "quantity": 10.0,
              "value": 10000.0,
              "currency": "USD",
              "suggestedCategory": "US_TBILL",
              "confidence": 0.94,
              "sourceRow": "TBILL 10 10000"
            }
          ]
        }
        ```

        Please review these holdings before final import.
        """

        let parser = GemmaStatementJSONParser()
        let accounts = parser.parse(response: rawModelOutput, activeCurrencies: [.usd])

        XCTAssertEqual(accounts.count, 1)
        let acc = accounts[0]
        XCTAssertEqual(acc.accountName, "Charles Schwab Individual")
        XCTAssertEqual(acc.institution, "Charles Schwab")
        XCTAssertEqual(acc.holdings.count, 2)

        XCTAssertEqual(acc.holdings[0].suggestedCategory, .usStockOrETF)
        XCTAssertEqual(acc.holdings[0].currency, .usd)
        XCTAssertEqual(acc.holdings[1].suggestedCategory, .usTreasuryBill)
    }

    func testJSONParserArrayOfAccounts() {
        let jsonArray = """
        [
          {
            "accountName": "HDFC Savings",
            "institution": "HDFC Bank",
            "confidence": 0.90,
            "holdings": [
              {
                "symbol": "INR_CASH",
                "name": "Savings Account Balance",
                "quantity": 1.0,
                "value": 500000.0,
                "currency": "INR",
                "suggestedCategory": "CASH",
                "confidence": 0.95,
                "sourceRow": "Balance: ₹5,00,000"
              }
            ]
          },
          {
            "accountName": "US Roth IRA",
            "institution": "Fidelity",
            "confidence": 0.92,
            "holdings": [
              {
                "symbol": "VOO",
                "name": "Vanguard S&P 500 ETF",
                "quantity": 50.0,
                "value": 25000.0,
                "currency": "USD",
                "suggestedCategory": "US_ROTH_IRA",
                "confidence": 0.95,
                "sourceRow": "VOO 50 25000"
              }
            ]
          }
        ]
        """

        let parser = GemmaStatementJSONParser()
        let accounts = parser.parse(response: jsonArray, activeCurrencies: [.inr, .usd])

        XCTAssertEqual(accounts.count, 2)
        XCTAssertEqual(accounts[0].institution, "HDFC Bank")
        XCTAssertEqual(accounts[0].holdings[0].suggestedCategory, .cashSavings)
        XCTAssertEqual(accounts[1].institution, "Fidelity")
        XCTAssertEqual(accounts[1].holdings[0].suggestedCategory, .usRothIRA)
    }

    func testCategoryOverridesAndConversionToCoreModels() {
        let extractedHolding = GemmaExtractedHolding(
            symbol: "MYSTERY_CORP",
            name: "Mystery Corporation Bond",
            quantity: Decimal(50),
            value: Decimal(50000),
            currency: .usd,
            suggestedCategory: .other,
            confidence: 0.45,
            sourceRow: "MYSTERY_CORP 50 50000"
        )

        // Without override, should default to .other because confidence < 0.70
        let parsedDefault = extractedHolding.toParsedHolding()
        XCTAssertEqual(parsedDefault.category, .other)

        // User overrides in review UI to US Equity
        let parsedOverridden = extractedHolding.toParsedHolding(effectiveCategory: .usStockOrETF)
        XCTAssertEqual(parsedOverridden.category, .usStockOrETF)
        XCTAssertEqual(parsedOverridden.jurisdiction, .unitedStates)
        XCTAssertEqual(parsedOverridden.quantity, 50)
        XCTAssertEqual(parsedOverridden.averageCostBasisNative, 1000)
    }

    func testMalformedJSONReturnsEmptyGracefully() {
        let parser = GemmaStatementJSONParser()
        let accounts = parser.parse(response: "Sorry, I could not identify any financial table.")
        XCTAssertTrue(accounts.isEmpty)
    }

    func testExtractJSONStripsCommentsAndTrailingCommas() throws {
        let response = """
        Here you go:
        ```json
        {
          "transactions": [
            {"amount": 850.0},
            // ... more transactions
          ],
        }
        ```
        """
        let json = try XCTUnwrap(GemmaStatementJSONParser().extractJSONSubstring(from: response))
        let object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
        XCTAssertEqual((object?["transactions"] as? [Any])?.count, 1)
    }
}
