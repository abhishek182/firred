import XCTest
@testable import FirredCore

final class StatementCheckInTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    private func record(_ account: UUID, month: Date) -> StatementImportRecord {
        StatementImportRecord(
            accountId: account, accountName: "Alpha Bank", statementMonth: month, fileName: "s.pdf",
            currency: .inr, totalSpendBase: 0, totalExcludedTransfersBase: 0, totalInflowsBase: 0, transactionCount: 0
        )
    }

    func testStatementMonthUsesMidpointRegardlessOfRowOrder() {
        let descending = [date(2026, 11, 30), date(2026, 11, 15), date(2026, 11, 1)]
        XCTAssertEqual(StatementCheckIn.statementMonth(transactionDates: descending, fallback: date(2026, 12, 7), calendar: cal),
                       date(2026, 11, 1).startOfMonth(cal))
    }

    func testStatementMonthForCycleStraddlingTwoMonths() {
        let dates = [date(2026, 12, 6), date(2026, 11, 7)]
        XCTAssertEqual(StatementCheckIn.statementMonth(transactionDates: dates, fallback: date(2026, 12, 7), calendar: cal),
                       date(2026, 11, 1).startOfMonth(cal))
    }

    func testStatementMonthFallsBackWithoutRows() {
        XCTAssertEqual(StatementCheckIn.statementMonth(transactionDates: [], fallback: date(2026, 12, 7), calendar: cal),
                       date(2026, 12, 1).startOfMonth(cal))
    }

    func testDueMonthIsPreviousMonthAcrossYearBoundary() {
        XCTAssertEqual(StatementCheckIn.dueMonth(asOf: date(2027, 1, 5), calendar: cal), date(2026, 12, 1).startOfMonth(cal))
    }

    /// Regression: a November statement imported on 7 December must count for December's check-in.
    func testLastMonthsStatementCountsAsImported() {
        let a = UUID(), b = UUID(), c = UUID()
        let imports = [
            record(a, month: date(2026, 11, 1)),   // due month
            record(b, month: date(2026, 12, 1)),   // later month also counts
            record(c, month: date(2026, 10, 1)),   // stale
        ]
        let ids = StatementCheckIn.importedAccountIds(imports, asOf: date(2026, 12, 7), calendar: cal)
        XCTAssertEqual(ids, [a, b])
    }
}

private extension Date {
    func startOfMonth(_ cal: Calendar) -> Date { StatementCheckIn.monthStart(of: self, calendar: cal) }
}

final class StatementDateTests: XCTestCase {
    private let cal = Calendar(identifier: .gregorian)

    func testTwoDigitYearRowParsesAs2026() {
        let parser = GemmaBankStatementJSONParser()
        let json = #"{"transactions":[{"date":"15-11-26","narration":"UPI-GROCER","amount":500,"direction":"DEBIT"}]}"#
        let result = parser.parse(response: json)
        XCTAssertEqual(result.flatMap { $0.transactions.first.map { cal.component(.year, from: $0.date) } }, 2026)
    }

    func testHeuristicParserReadsTwoDigitYearAs2026() {
        let text = """
        Opening Balance: INR 10,000.00   Closing Balance: INR 9,500.00
        15-11-26 UPI-GROCER 500.00 9,500.00
        """
        let result = BankStatementHeuristicParser().parse(text: text, currency: .inr, knownSelfAccountHints: [])
        XCTAssertEqual(result.transactions.first.map { cal.component(.year, from: $0.date) }, 2026)
    }

    func testFixingTwoDigitYearLeavesFourDigitYearsAlone() {
        let d = cal.date(from: DateComponents(year: 2026, month: 11, day: 15))!
        XCTAssertEqual(StatementDate.fixingTwoDigitYear(d), d)
        let ancient = cal.date(from: DateComponents(year: 26, month: 11, day: 15, hour: 12))!
        XCTAssertEqual(cal.dateComponents([.year, .month, .day], from: StatementDate.fixingTwoDigitYear(ancient)),
                       DateComponents(year: 2026, month: 11, day: 15))
    }
}
