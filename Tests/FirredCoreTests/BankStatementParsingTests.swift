import XCTest
@testable import FirredCore

final class BankStatementParsingTests: XCTestCase {

    func testGemmaBankStatementJSONParserDecodesAndExcludesSelfTransfers() throws {
        let jsonResponse = """
        Here is the extracted statement:
        ```json
        {
          "institution": "HDFC Bank",
          "openingBalance": 500000.0,
          "closingBalance": 420000.0,
          "transactions": [
            {
              "date": "2026-11-05",
              "narration": "CRED CLUB CC BILL PAYMENT",
              "merchant": "CRED",
              "amount": 55000.0,
              "direction": "DEBIT",
              "channel": "CC_BILL",
              "category": "CREDIT_CARD_BILL",
              "isSelfTransfer": false
            },
            {
              "date": "2026-11-08",
              "narration": "UPI-SWIGGY-1234",
              "merchant": "Swiggy",
              "amount": 1200.0,
              "direction": "DEBIT",
              "channel": "UPI",
              "category": "FOOD_DINING",
              "isSelfTransfer": false
            },
            {
              "date": "2026-11-10",
              "narration": "IMPS TO ICICI OWN A/C",
              "merchant": "ICICI Savings",
              "amount": 25000.0,
              "direction": "DEBIT",
              "channel": "NEFT_IMPS",
              "category": "SELF_TRANSFER",
              "isSelfTransfer": true
            },
            {
              "date": "2026-11-15",
              "narration": "SAVINGS INTEREST CREDIT",
              "merchant": "HDFC Interest",
              "amount": 1200.0,
              "direction": "CREDIT",
              "channel": "INTEREST",
              "category": "INCOME_INFLOW",
              "isSelfTransfer": false
            }
          ]
        }
        ```
        """

        let parser = GemmaBankStatementJSONParser()
        let result = try XCTUnwrap(parser.parse(response: jsonResponse))

        XCTAssertEqual(result.institution, "HDFC Bank")
        XCTAssertEqual(result.openingBalanceNative, Decimal(500000))
        XCTAssertEqual(result.closingBalanceNative, Decimal(420000))
        XCTAssertEqual(result.transactions.count, 4)

        let trueSpend = result.transactions
            .filter { $0.direction == .debit && !$0.isExcludedFromSpend }
            .reduce(Decimal.zero) { $0 + $1.amountNative }
        XCTAssertEqual(trueSpend, Decimal(56200))

        let selfTransfer = result.transactions.first { $0.spendCategory == .selfTransfer }
        XCTAssertEqual(selfTransfer?.isExcludedFromSpend, true)
    }

    func testSWRCalculatorTrailing12MonthsAndYTDFiltering() {
        let calculator = SWRCalculator()
        let calendar = Calendar(identifier: .gregorian)
        let asOf = calendar.date(from: DateComponents(year: 2026, month: 11, day: 15))!
        let accountId = UUID()

        let currentYearTx = WithdrawalRecord(
            date: calendar.date(from: DateComponents(year: 2026, month: 10, day: 1))!,
            amountNative: 120_000,
            currency: .inr,
            amountInBaseCurrency: 120_000,
            sourceAccountId: accountId,
            sourceAccountName: "HDFC Savings",
            sourceJurisdiction: .india,
            expenseType: .essentialBaseline,
            category: "Oct 2026"
        )
        let priorYearWithinTTM = WithdrawalRecord(
            date: calendar.date(from: DateComponents(year: 2025, month: 12, day: 1))!,
            amountNative: 100_000,
            currency: .inr,
            amountInBaseCurrency: 100_000,
            sourceAccountId: accountId,
            sourceAccountName: "HDFC Savings",
            sourceJurisdiction: .india,
            expenseType: .discretionary,
            category: "Dec 2025"
        )
        let staleTx = WithdrawalRecord(
            date: calendar.date(from: DateComponents(year: 2024, month: 5, day: 1))!,
            amountNative: 500_000,
            currency: .inr,
            amountInBaseCurrency: 500_000,
            sourceAccountId: accountId,
            sourceAccountName: "HDFC Savings",
            sourceJurisdiction: .india,
            expenseType: .oneOffCapital,
            category: "Old"
        )

        let records = [currentYearTx, priorYearWithinTTM, staleTx]
        let ytd = calculator.calculateYearToDateSpend(withdrawals: records, asOf: asOf, baseCurrency: .inr)
        let ttm = calculator.calculateTrailing12MonthSpend(withdrawals: records, asOf: asOf, baseCurrency: .inr)
        let annualized = calculator.calculateAnnualizedActualSpend(
            withdrawals: records,
            asOf: asOf,
            fallbackAnnualBaseline: 1_800_000,
            baseCurrency: .inr
        )

        XCTAssertEqual(ytd, 120_000)
        XCTAssertEqual(ttm, 220_000)
        // 2 distinct months observed in TTM (Dec 2025, Oct 2026): (220_000 / 2) * 12 = 1_320_000
        XCTAssertEqual(annualized, 1_320_000)

        let emptyFallback = calculator.calculateAnnualizedActualSpend(
            withdrawals: [],
            asOf: asOf,
            fallbackAnnualBaseline: 1_800_000,
            baseCurrency: .inr
        )
        XCTAssertEqual(emptyFallback, 1_800_000)
    }

    func testUserProfileAndWithdrawalRecordLegacyDecodingDefaults() throws {
        let legacyProfileJSON = """
        {
          "name": "Abhishek",
          "currentAge": 37,
          "lifeExpectancyAge": 95,
          "homeCountry": "IN",
          "baseCurrency": "INR"
        }
        """.data(using: .utf8)!

        let decodedProfile = try JSONDecoder().decode(UserProfile.self, from: legacyProfileJSON)
        XCTAssertEqual(decodedProfile.monthlyCheckInDay, 1)
        XCTAssertEqual(decodedProfile.isMonthlyReminderEnabled, true)
        XCTAssertNil(decodedProfile.lastMonthlyCheckInDate)
    }

    func testGemmaBankStatementJSONParserHandlesSnakeCaseAndFormattedStrings() throws {
        let jsonResponse = """
        {
          "institution": "IDFC First Bank",
          "opening_balance": "₹5,00,000.00",
          "closing_balance": "4,20,000.50",
          "transactions": [
            {
              "date": "2026-11-05",
              "narration": "UPI-SWIGGY-1234",
              "merchant": "Swiggy",
              "amount": "1,200.00",
              "direction": "DEBIT",
              "channel": "UPI",
              "category": "FOOD_DINING",
              "is_self_transfer": false
            }
          ]
        }
        """

        let parser = GemmaBankStatementJSONParser()
        let result = try XCTUnwrap(parser.parse(response: jsonResponse))

        XCTAssertEqual(result.institution, "IDFC First Bank")
        XCTAssertEqual(result.openingBalanceNative, Decimal(string: "500000.00"))
        XCTAssertEqual(result.closingBalanceNative, Decimal(string: "420000.50"))
        XCTAssertEqual(result.transactions.count, 1)
        XCTAssertEqual(result.transactions.first?.amountNative, Decimal(string: "1200.00"))
    }

    func testHeuristicParserExtractsSameLineAndMultiLineAndColumnarBalances() {
        let parser = BankStatementHeuristicParser()

        // 1. Both on same line
        let sameLineText = """
        HDFC Bank Statement
        Opening Balance: INR 5,00,000.00   Closing Balance: INR 4,20,000.00
        05/11/2026 UPI-SWIGGY 1,200.00 4,98,800.00
        """
        let sameLineResult = parser.parse(text: sameLineText, currency: .inr)
        XCTAssertEqual(sameLineResult.openingBalanceNative, Decimal(string: "500000.00"))
        XCTAssertEqual(sameLineResult.closingBalanceNative, Decimal(string: "420000.00"))

        // 2. Multi-line label + value
        let multiLineText = """
        ICICI Bank
        Opening Balance
        ₹ 2,50,000.00
        Closing Balance
        ₹ 1,95,000.00
        """
        let multiLineResult = parser.parse(text: multiLineText, currency: .inr)
        XCTAssertEqual(multiLineResult.openingBalanceNative, Decimal(string: "250000.00"))
        XCTAssertEqual(multiLineResult.closingBalanceNative, Decimal(string: "195000.00"))

        // 3. Columnar summary table + transaction table header + reverse chronological rows
        let columnarText = """
        IDFC FIRST Bank
        Opening Balance    Total Debits    Total Credits    Closing Balance
        3,00,000.00        15,000.00       5,000.00         2,90,000.00
        Date    Narration    Debit    Credit    Closing Balance
        15 Nov 2026  UPI/SWIGGY  5,000.00  2,90,000.00
        05 Nov 2026  NEFT CR SALARY  5,000.00  2,95,000.00
        """
        let columnarResult = parser.parse(text: columnarText, currency: .inr)
        XCTAssertEqual(columnarResult.openingBalanceNative, Decimal(string: "300000.00"))
        XCTAssertEqual(columnarResult.closingBalanceNative, Decimal(string: "290000.00"))

        // 4. Reverse chronological running balance fallback when no summary header is present
        let reverseChronoNoHeader = """
        Axis Bank
        Date    Narration    Amount    Closing Balance
        20/11/2026  UPI-AMAZON  2,000.00  1,48,000.00
        10/11/2026  UPI-ZOMATO  1,000.00  1,50,000.00
        """
        let reverseResult = parser.parse(text: reverseChronoNoHeader, currency: .inr)
        XCTAssertEqual(reverseResult.closingBalanceNative, Decimal(string: "148000.00"))

        // 5. IDFC First Bank wrapped summary header + later 0.00 section
        let idfcFirstText = """
        TRANSACTION ACCOUNTS
        SAVINGS ACCOUNT DETAILS FOR A/C : 10000000001
        Opening Balance Number of Number of Deposits Withdrawals Deposits Closing Balance
        (INR) Withdrawals (INR) (INR) (INR)
        68,494.08 CR 000 002 0.00 4,256.00 72,750.08 CR
        Date and Time Value Date Transaction Details Ref/Cheque No. Withdrawals (INR) Deposits (INR) Balance (INR)
        opening balance 68,494.08 CR
        29 Nov 26 05:33 29 Nov 26 MONTHLY FD INTEREST CREDIT 4,138.00 72,632.08 CR
        30 Nov 26 01:58 30 Nov 26 MONTHLY INTEREST CREDIT 118.00 72,750.08 CR
        FIXED DEPOSIT SUMMARY
        Closing Balance (INR) 0.00
        """
        let idfcResult = parser.parse(text: idfcFirstText, currency: .inr)
        XCTAssertEqual(idfcResult.openingBalanceNative, Decimal(string: "68494.08"))
        XCTAssertEqual(idfcResult.closingBalanceNative, Decimal(string: "72750.08"))
    }

    func testExcludesFixedDepositAndTermDepositSectionsAndMarksFDCreationAsExcluded() {
        let parser = BankStatementHeuristicParser()

        let multiSectionStatement = """
        TRANSACTION ACCOUNTS
        SAVINGS ACCOUNT DETAILS FOR A/C : 10000000001
        Opening Balance    Number of Withdrawals    Closing Balance
        68,494.08 CR       001                      62,750.08 CR
        Date and Time    Value Date    Transaction Details    Withdrawals (INR)    Deposits (INR)    Balance (INR)
        29 Nov 26 05:33  29 Nov 26     MONTHLY FD INTEREST CREDIT    4,138.00    72,632.08 CR
        30 Nov 26 10:00  30 Nov 26     FIXED DEPOSIT CREATION        9,882.00    62,750.08 CR

        FIXED DEPOSITS
        TERM DEPOSIT DETAILS FOR A/C : 900012345
        Opening Balance    Closing Balance
        7,00,000.00        0.00
        29 Jan 26  Mr. Test User INR Monthly Payout 7 Payout  7,00,000.00

        TERM DEPOSITS
        15 Feb 26  TERM DEPOSIT MATURITY  5,00,000.00  5,00,000.00
        """

        let result = parser.parse(text: multiSectionStatement, currency: .inr)
        XCTAssertEqual(result.openingBalanceNative, Decimal(string: "68494.08"))
        XCTAssertEqual(result.closingBalanceNative, Decimal(string: "62750.08"))
        XCTAssertEqual(result.transactions.count, 2)
        XCTAssertFalse(result.transactions.contains { $0.narration.contains("Monthly Payout") })
        XCTAssertFalse(result.transactions.contains { $0.narration.contains("MATURITY") })

        let fdCreation = result.transactions.first { $0.narration.contains("FIXED DEPOSIT CREATION") }
        XCTAssertEqual(fdCreation?.spendCategory, .investmentTransfer)
        XCTAssertEqual(fdCreation?.isExcludedFromSpend, true)
    }

    func testHDFCBottomSummaryDoesNotCorruptLastTransaction() {
        let parser = BankStatementHeuristicParser()

        let hdfcStatement = """
        HDFC BANK LIMITED
        30/11/26  UPI-SWIGGY-1234  640.00  36,32,079.75
        SUMMARY
        Opening Balance    Debit Amount    Credit Amount    Closing Balance
        3,00,000.00        10,00,000.00    43,32,079.75     36,32,079.75
        Debit Count    Credit Count
        25             13
        Total Withdrawal Balance*** : 36,31,881.75
        Total Sweep In FD Linked**  : 0.00
        """

        let result = parser.parse(text: hdfcStatement, currency: .inr)
        XCTAssertEqual(result.openingBalanceNative, Decimal(string: "300000.00"))
        XCTAssertEqual(result.closingBalanceNative, Decimal(string: "3632079.75"))
        XCTAssertEqual(result.transactions.count, 1)
        XCTAssertEqual(result.transactions.first?.amountNative, Decimal(string: "640.00"))
    }

    func testHeuristicDoesNotFoldStandaloneClosingBalanceIntoLastRow() {
        let text = """
        HDFC BANK LTD Savings Account Statement
        Opening Balance: 2,50,000.00
        Date        Narration                          Withdrawal   Deposit     Balance
        02/11/2026  UPI-SWIGGY-ORDER                    850.00                  2,49,150.00
        05/11/2026  NEFT-INTEREST CREDIT                            12,000.00   2,61,150.00
        10/11/2026  ATM CASH WDL                        5,000.00                2,56,150.00
        18/11/2026  BILLPAY ELECTRICITY BESCOM          2,340.00                2,53,810.00
        Closing Balance: 2,53,810.00
        """
        let result = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertEqual(result.transactions.count, 4)
        XCTAssertEqual(result.transactions.last?.amountNative, Decimal(2340))
        XCTAssertEqual(result.closingBalanceNative, Decimal(253810))
        XCTAssertTrue(result.reconciles())
    }

    func testPreferredFallsBackToHeuristicWhenAIRowsDoNotReconcile() {
        func tx(_ amount: Decimal, _ direction: TransactionDirection) -> ExtractedBankTransaction {
            ExtractedBankTransaction(
                date: Date(), narration: "x", merchantOrCounterparty: "x", amountNative: amount,
                direction: direction, channel: .other, spendCategory: .otherSpend, isExcludedFromSpend: false
            )
        }
        let ai = BankStatementExtractionResult(
            openingBalanceNative: 1000, closingBalanceNative: 700,
            transactions: [tx(100, .debit)], usedOnDeviceAI: true
        )
        let heuristic = BankStatementExtractionResult(
            openingBalanceNative: 1000, closingBalanceNative: 700,
            transactions: [tx(100, .debit), tx(200, .debit)]
        )
        XCTAssertEqual(ai.reconciliationGap, Decimal(200))
        XCTAssertFalse(BankStatementExtractionResult.preferred(ai: ai, heuristic: heuristic).usedOnDeviceAI)

        let goodAI = BankStatementExtractionResult(
            openingBalanceNative: 1000, closingBalanceNative: 700,
            transactions: [tx(300, .debit)], usedOnDeviceAI: true
        )
        XCTAssertTrue(BankStatementExtractionResult.preferred(ai: goodAI, heuristic: heuristic).usedOnDeviceAI)
    }

    func testMergedDropsNumbersNotInSourceAndPrefersLabelBalances() {
        let source = """
        ICICI BANK Opening Balance 1,50,000.00
        01/11/2026 UPI/ZERODHA 10,000.00 1,40,000.00
        Closing Balance 1,40,000.00
        """
        let echoed = ExtractedBankTransaction(
            date: Date(), narration: "UPI-SWIGGY-12345", merchantOrCounterparty: "Swiggy", amountNative: 640,
            direction: .debit, channel: .upi, spendCategory: .foodDining, isExcludedFromSpend: false
        )
        let real = ExtractedBankTransaction(
            date: Date(), narration: "UPI/ZERODHA", merchantOrCounterparty: "Zerodha", amountNative: 10000,
            direction: .debit, channel: .upi, spendCategory: .investmentTransfer, isExcludedFromSpend: true
        )
        let ai = BankStatementExtractionResult(
            openingBalanceNative: Decimal(string: "150000.00"), closingBalanceNative: 195000,
            transactions: [echoed, real], usedOnDeviceAI: true
        )
        let heuristic = BankStatementExtractionResult(closingBalanceNative: Decimal(string: "140000.00"))

        let merged = BankStatementExtractionResult.merged(ai: ai, heuristic: heuristic, sourceText: source)
        XCTAssertEqual(merged.openingBalanceNative, Decimal(string: "150000.00"))
        XCTAssertEqual(merged.closingBalanceNative, Decimal(string: "140000.00"))
        XCTAssertEqual(merged.transactions.map(\.amountNative), [10000])
        XCTAssertTrue(merged.reconciles())
    }

    func testBroughtForwardOpeningAndPageTotalsEndTable() {
        let text = """
        Statement of Transactions in Savings Account XXXX1234 in INR
        DATE MODE PARTICULARS DEPOSITS WITHDRAWALS BALANCE
        01-11-2026 B/F 1,00,000.00
        03-11-2026 UPI/GROCER/abc 2,500.00 97,500.00
        10-11-2026 NEFT/INTEREST 1,200.00 98,700.00
        Total: 1,200.00 2,500.00 98,700.00
        Legend: page 1 of 2 10 items
        DATE MODE PARTICULARS DEPOSITS WITHDRAWALS BALANCE
        20-11-2026 ATM/CASH 8,700.00 90,000.00
        Total: 0.00 8,700.00 90,000.00
        """
        let r = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertEqual(r.openingBalanceNative, Decimal(100000))
        XCTAssertEqual(r.closingBalanceNative, Decimal(90000))
        XCTAssertEqual(r.transactions.count, 3)
        XCTAssertTrue(r.reconciles())
    }

    func testZeroDepositColumnAndInlineSummaryTotals() {
        let text = """
        Date Value Date Description Withdrawals Deposits Running Balance
        01/11/2026 01/11/2026 B/F ... 2,00,000.00
        05/11/2026 05/11/2026
        UPI/123/To:tiffin/Paid via UPI
        100.00 0.00 1,99,900.00
        09/11/2026 09/11/2026
        NEFT/IN/salary
        0.00 50,000.00 2,49,900.00
        Opening Balance : 2,00,000.00 Total Withdrawals : 100.00 Total Deposits: 50,000.00 Closing Balance : 2,49,900.00
        """
        let r = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertEqual(r.transactions.map(\.amountNative), [100, 50000])
        XCTAssertEqual(r.transactions.map(\.direction), [.debit, .credit])
        XCTAssertEqual(r.statementDebitTotalNative, Decimal(100))
        XCTAssertEqual(r.statementCreditTotalNative, Decimal(50000))
        XCTAssertEqual(r.totalOutflowNative, Decimal(100))
        XCTAssertTrue(r.reconciles())
    }

    func testStackedSummaryTotalsGiveOutflowWhenRowsAreUnreadable() {
        let text = """
        Opening Balance Limit
        : 4,00,000.00 : 0.00
        01/11/2026 03/11/2026 04/11/2026 UPI-A UPI-B
        13,000.00 50,000.00 3,37,000.00
        SUMMARY
        Opening Balance
        4,00,000.00
        Debit Amount
        1,50,000.00
        Debit Count
        25
        Credit Amount
        2,00,000.00
        Closing Balance
        4,50,000.00
        """
        let r = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertEqual(r.openingBalanceNative, Decimal(400000))
        XCTAssertEqual(r.closingBalanceNative, Decimal(450000))
        XCTAssertFalse(r.reconciles())
        XCTAssertEqual(r.totalOutflowNative, Decimal(150000))
    }

    func testSummaryTotalsIgnoredWhenTheyDoNotTieOut() {
        let text = """
        Opening Balance : 1,000.00 Total Withdrawals : 999.00 Total Deposits: 1.00 Closing Balance : 500.00
        """
        let r = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertNil(r.statementDebitTotalNative)
        XCTAssertNil(r.totalOutflowNative)
    }
}
