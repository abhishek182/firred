import Foundation

/// Monthly statement check-in: which month a bank statement covers, and which month's statements are due.
///
/// A statement for month M is only available in month M+1, so a check-in made in December asks for
/// November's statements. Statements for the due month or any later month count as imported.
public enum StatementCheckIn {
    /// First day of the month a statement covers: the month holding the midpoint of its transaction dates.
    /// Works whatever order rows come in, and for cycles that straddle two months (e.g. 7 Nov – 6 Dec → November).
    public static func statementMonth(transactionDates: [Date], fallback: Date, calendar: Calendar = .current) -> Date {
        guard let first = transactionDates.min(), let last = transactionDates.max() else {
            return monthStart(of: fallback, calendar: calendar)
        }
        let midpoint = first.addingTimeInterval(last.timeIntervalSince(first) / 2)
        return monthStart(of: midpoint, calendar: calendar)
    }

    /// First day of the month whose statements a check-in on `date` asks for: the previous calendar month.
    public static func dueMonth(asOf date: Date, calendar: Calendar = .current) -> Date {
        let thisMonth = monthStart(of: date, calendar: calendar)
        return calendar.date(byAdding: .month, value: -1, to: thisMonth) ?? thisMonth
    }

    /// Accounts with a statement imported for the due month or later.
    public static func importedAccountIds(
        _ imports: [StatementImportRecord],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> Set<UUID> {
        let due = dueMonth(asOf: date, calendar: calendar)
        return Set(imports
            .filter { monthStart(of: $0.statementMonth, calendar: calendar) >= due }
            .map(\.accountId))
    }

    public static func monthStart(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }
}
