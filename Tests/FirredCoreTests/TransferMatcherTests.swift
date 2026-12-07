import XCTest
@testable import FirredCore

/// All names, amounts and reference numbers here are made up.
final class TransferMatcherTests: XCTestCase {
    private let checking = UUID()
    private let savings = UUID()
    private let importId = UUID()

    private func day(_ d: Int, month: Int = 3) -> Date {
        var c = DateComponents()
        c.year = 2026; c.month = month; c.day = d; c.hour = 12
        return Calendar(identifier: .gregorian).date(from: c)!
    }

    private func tx(
        _ account: UUID, _ d: Int, _ amount: Decimal, _ dir: TransactionDirection, _ narration: String,
        channel: PaymentChannel = .other, category: SpendCategory = .otherSpend, month: Int = 3
    ) -> BankTransaction {
        BankTransaction(
            accountId: account, accountName: account == checking ? "Alpha Bank" : "Beta Bank",
            date: day(d, month: month), narration: narration, amountNative: amount, currency: .inr,
            amountInBaseCurrency: amount, direction: dir, channel: channel,
            spendCategory: dir == .credit ? .incomeInflow : category, statementImportId: importId
        )
    }

    // MARK: Pairing

    func testPairsTransferByReferenceNumberAcrossAccounts() {
        let out = tx(checking, 4, 25_000, .debit, "MMT/IMPS/512345678901/IMPS transactio/JANE", channel: .neftImpsRtgs)
        let into = tx(savings, 4, 25_000, .credit, "IMPS-512345678901-Jane Doe-ALPH-xxxx1234-IMPS", channel: .neftImpsRtgs)
        let result = TransferMatcher().classify([out, into])

        XCTAssertEqual(result.matches.count, 1)
        XCTAssertTrue(result.matches[0].referenceMatched)
        XCTAssertEqual(result.role(of: out.id), .ownTransfer)
        XCTAssertEqual(result.role(of: into.id), .ownTransfer)
        XCTAssertEqual(result.counterpart(of: out.id), into.id)
    }

    func testPairsLargeTransferByAmountAndDateWindow() {
        let out = tx(checking, 28, 300_000, .debit, "NEFT DR-BETA0001-FUNDS", channel: .neftImpsRtgs)
        let into = tx(savings, 1, 300_000, .credit, "RTGS Cr-ALPH0000123-FUNDS", channel: .neftImpsRtgs, month: 4)
        // 28 Mar → 1 Apr is 4 days: outside the default window, inside a wider one.
        XCTAssertTrue(TransferMatcher().classify([out, into]).matches.isEmpty)
        XCTAssertEqual(TransferMatcher(dateWindowDays: 5).classify([out, into]).matches.count, 1)
    }

    func testDoesNotPairSmallUnhintedAmounts() {
        let pay = tx(checking, 10, 500, .debit, "UPI/SHOP/xyz@ybl", channel: .upi)
        let refund = tx(savings, 10, 500, .credit, "UPI/FRIEND/abc@okaxis", channel: .upi)
        let result = TransferMatcher().classify([pay, refund])
        XCTAssertTrue(result.matches.isEmpty)
        XCTAssertEqual(result.role(of: pay.id), .spend)
        XCTAssertEqual(result.role(of: refund.id), .otherInflow)
    }

    func testSelfHintAllowsSmallTransferToPair() {
        let out = tx(checking, 10, 2_000, .debit, "UPI/JANE DOE/jane@ybl", channel: .upi)
        let into = tx(savings, 11, 2_000, .credit, "UPI/FROM JANE DOE", channel: .upi)
        let result = TransferMatcher(selfHints: ["Jane Doe"]).classify([out, into])
        XCTAssertEqual(result.matches.count, 1)
        XCTAssertFalse(result.matches[0].referenceMatched)
    }

    func testDoesNotPairWithinSameAccountOrCardBill() {
        let a = tx(checking, 5, 50_000, .debit, "CC BILL PAYMENT", channel: .creditCardBill, category: .creditCardBill)
        let b = tx(savings, 5, 50_000, .credit, "NEFT CR-SOMEONE", channel: .neftImpsRtgs)
        let c = tx(checking, 5, 50_000, .credit, "NEFT CR-SOMEONE ELSE", channel: .neftImpsRtgs)
        let result = TransferMatcher().classify([a, b, c])
        XCTAssertTrue(result.matches.isEmpty)
    }

    func testPrefersReferenceMatchAndClosestDate() {
        let out = tx(checking, 10, 40_000, .debit, "IMPS/598765432109/TO SELF", channel: .neftImpsRtgs)
        let decoy = tx(savings, 10, 40_000, .credit, "NEFT CR-OTHER", channel: .neftImpsRtgs)
        let real = tx(savings, 12, 40_000, .credit, "IMPS 598765432109 CR", channel: .neftImpsRtgs)
        let result = TransferMatcher().classify([out, decoy, real])
        XCTAssertEqual(result.counterpart(of: out.id), real.id)
        XCTAssertEqual(result.role(of: decoy.id), .otherInflow)
    }

    func testUnmatchedSelfTransferIsFlagged() {
        let out = tx(checking, 3, 15_000, .debit, "IB FUNDS TRANSFER TO OWN A/C", channel: .neftImpsRtgs)
        let result = TransferMatcher().classify([out])
        XCTAssertEqual(result.role(of: out.id), .ownTransfer)
        XCTAssertTrue(result.unmatchedOwnTransferIds.contains(out.id))
    }

    // MARK: Unpaired tagging

    func testTagsPortfolioDividendInterestAndInvestment() {
        let rows = [
            tx(checking, 2, 12_000, .credit, "NEFT CR-MIRAE ASSET MF REDEMPTION"),
            tx(checking, 3, 80_000, .credit, "NEFT-ZERODHA BROKING LTD-PAYOUT"),
            tx(checking, 4, 200_000, .credit, "FD MATURITY PROCEEDS 0001"),
            tx(checking, 5, 310, .credit, "ACH/SOMECORPLTD/123456"),
            tx(checking, 6, 95, .credit, "ACH/SOMEAMC MUTUAL FUND IDCW/77"),
            tx(checking, 7, 1_250, .credit, "CREDIT INTEREST CAPITALISED"),
            tx(checking, 8, 600, .credit, "CMS/XYZ LTD/Final Dividend 2026"),
            tx(checking, 9, 5_000, .debit, "ACH/Groww/MANDATE/0001"),
            tx(checking, 9, 1_800, .debit, "UPI/GROCER/abc@ybl", channel: .upi, category: .upiEveryday),
            tx(checking, 9, 3_000, .credit, "NEFT CR-ACME P2P PLATFORM"),
        ]
        let r = TransferMatcher(portfolioHints: ["acme p2p"]).classify(rows)
        XCTAssertEqual(rows.map { r.role(of: $0.id)! }, [
            .portfolioWithdrawal, .portfolioWithdrawal, .portfolioWithdrawal,
            .dividend, .dividend, .interest, .dividend,
            .investment, .spend, .portfolioWithdrawal,
        ])
    }

    func testReferenceTokensIgnoreShortNumbers() {
        XCTAssertEqual(TransferMatcher.referenceTokens(in: "UPI/123/abc"), [])
        XCTAssertTrue(TransferMatcher.referenceTokens(in: "UTR512345678901X").contains("512345678901"))
    }

    // MARK: Monthly cashflow

    func testBalanceDeltaSpendCancelsOwnTransfersAndInvestments() {
        // Checking: opens 100k, gets a 60k MF redemption, sends 30k to savings, pays 5k SIP, spends the rest.
        let rows = [
            tx(checking, 2, 60_000, .credit, "NEFT CR-SOMEAMC MUTUAL FUND REDEMPTION"),
            tx(checking, 4, 30_000, .debit, "IMPS/511122223333/TRANSFER", channel: .neftImpsRtgs),
            tx(checking, 5, 5_000, .debit, "ACH/Groww/MANDATE/0001"),
            tx(checking, 9, 22_000, .debit, "UPI/RENT/landlord@ybl", channel: .upi),
            tx(savings, 4, 30_000, .credit, "IMPS 511122223333 CR", channel: .neftImpsRtgs),
            tx(savings, 20, 400, .credit, "SB INTEREST"),
        ]
        let classification = TransferMatcher().classify(rows)
        let calc = MonthlyCashflowCalculator()

        let checkingFlow = calc.cashflow(
            for: AccountMonthStatement(accountId: checking, month: day(1), openingBalanceNative: 100_000, closingBalanceNative: 95_000),
            transactions: rows, classification: classification
        )
        // 100k + 60k − 95k − (30k own + 5k SIP) = 30k. Rows only show 22k: the 8k the parser missed still counts.
        XCTAssertEqual(checkingFlow.method, .balanceDelta)
        XCTAssertEqual(checkingFlow.spendNative, 30_000)
        XCTAssertEqual(checkingFlow.inflow(.portfolioWithdrawal), 60_000)
        XCTAssertEqual(checkingFlow.outflow(.ownTransfer), 30_000)
        XCTAssertEqual(checkingFlow.outflow(.investment), 5_000)

        let savingsFlow = calc.cashflow(
            for: AccountMonthStatement(accountId: savings, month: day(1), openingBalanceNative: 10_000, closingBalanceNative: 40_400),
            transactions: rows, classification: classification
        )
        XCTAssertEqual(savingsFlow.spendNative, 0)
        XCTAssertEqual(savingsFlow.inflow(.ownTransfer), 30_000)
        XCTAssertEqual(savingsFlow.inflow(.interest), 400)

        let withdrawals = calc.portfolioWithdrawals(in: rows, classification: classification)
        XCTAssertEqual(withdrawals.map(\.amountNative), [60_000])
        XCTAssertEqual(withdrawals.first?.accountId, checking)
    }

    func testStatedCreditTotalOverridesRowsAndMissingBalancesFallBackToRows() {
        let rows = [
            tx(checking, 2, 1_000, .credit, "NEFT CR-SOMEONE"),
            tx(checking, 3, 700, .debit, "UPI/SHOP", channel: .upi),
        ]
        let c = TransferMatcher().classify(rows)
        let calc = MonthlyCashflowCalculator()

        let stated = calc.cashflow(
            for: AccountMonthStatement(accountId: checking, month: day(1), openingBalanceNative: 5_000,
                                       closingBalanceNative: 4_800, statedCreditTotalNative: 1_500),
            transactions: rows, classification: c
        )
        XCTAssertEqual(stated.totalInflowNative, 1_500)
        XCTAssertEqual(stated.spendNative, 1_700)

        let noBalances = calc.cashflow(
            for: AccountMonthStatement(accountId: checking, month: day(1)), transactions: rows, classification: c
        )
        XCTAssertEqual(noBalances.method, .rowSum)
        XCTAssertEqual(noBalances.spendNative, 700)
    }
}
