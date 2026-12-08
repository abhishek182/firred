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
