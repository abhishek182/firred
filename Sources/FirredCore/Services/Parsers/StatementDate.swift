import Foundation

/// Date helpers shared by statement parsers.
public enum StatementDate {
    /// `DateFormatter` reads "15-11-26" with "dd-MM-yyyy" as year 26 AD instead of 2026.
    /// Moves any year below 100 into 2000–2099; other dates pass through unchanged.
    public static func fixingTwoDigitYear(_ date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> Date {
        var cal = calendar
        cal.timeZone = TimeZone.current
        let year = cal.component(.year, from: date)
        guard year < 100, cal.component(.era, from: date) == 1 else { return date }
        return cal.date(byAdding: .year, value: 2000, to: date) ?? date
    }

    /// Parses `raw` with the first matching format, fixing two-digit years.
    static func parse(_ raw: String, formats: [String]) -> Date? {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        for format in formats {
            df.dateFormat = format
            if let d = df.date(from: raw) { return fixingTwoDigitYear(d) }
        }
        return nil
    }
}
