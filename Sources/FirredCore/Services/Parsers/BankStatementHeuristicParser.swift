import Foundation

/// Deterministic multi-line bank statement parser for Indian & US savings/checking PDFs and text exports.
/// Handles wrapped narrations, space-separated dates (e.g. "05 Nov 2026" in IDFC First), and running-balance direction inference.
public struct BankStatementHeuristicParser: Sendable {
    public init() {}

    public func parse(
        text: String,
        currency: CurrencyCode = .inr,
        knownSelfAccountHints: [String] = []
    ) -> BankStatementExtractionResult {
        let filteredText = Self.excludingFixedAndTermDepositSections(from: text)
        let lines = filteredText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let institution = detectInstitution(in: lines)
        var (openingBalance, closingBalance) = extractHeaderBalances(from: lines)

        // Second pass: group lines into transaction blocks starting with a date
        var blocks: [(date: Date, matchedDateLength: Int, text: String)] = []
        var stopAppendingToCurrentBlock = false
        for line in lines {
            if let (date, matchLen) = matchLeadingDate(in: line) {
                blocks.append((date: date, matchedDateLength: matchLen, text: line))
                stopAppendingToCurrentBlock = false
            } else if !blocks.isEmpty && !stopAppendingToCurrentBlock {
                let lower = line.lowercased()
                // Stop appending footer/summary/page-break noise to the last transaction block
                if isFooterOrSummaryBoundary(lower) {
                    stopAppendingToCurrentBlock = true
                    continue
                }
                blocks[blocks.count - 1].text += " " + line
            }
        }

        let isReverseChronological: Bool = {
            guard let firstDate = blocks.first?.date, let lastDate = blocks.last?.date else { return false }
            return firstDate > lastDate
        }()

        var transactions: [ExtractedBankTransaction] = []
        var previousRunningBalance: Decimal? = isReverseChronological ? nil : openingBalance
        var firstTransactionRunningBalance: Decimal? = nil
        var lastTransactionRunningBalance: Decimal? = nil

        for block in blocks {
            let bodyAfterDate = String(block.text.dropFirst(block.matchedDateLength))
            // The brought-forward row is the opening balance, not a transaction.
            if isBroughtForwardRow(block.text.lowercased()) { continue }
            let amounts = extractDecimalTokens(from: bodyAfterDate)
            guard !amounts.isEmpty else { continue }

            // Determine transaction amount and running balance
            let txAmount: Decimal
            let currentBalance: Decimal?
            if amounts.count >= 2 {
                // Standard bank row: [..., withdrawal?, deposit?, runningBalance]; the empty column may print as 0.00
                txAmount = amounts.dropLast().last(where: { $0 > 0 }) ?? 0
                currentBalance = amounts.last
            } else {
                txAmount = amounts[0]
                currentBalance = nil
            }
            guard txAmount > 0 else { continue }

            // Infer direction: prefer running balance delta when available, otherwise narration cues
            let lower = block.text.lowercased()
            let direction: TransactionDirection
            if let prev = previousRunningBalance, let curr = currentBalance {
                if isReverseChronological {
                    // When newest is first, a credit increases balance relative to the next (older) row,
                    // so moving down the list: curr < prev means the earlier (upper) row was a credit.
                    if curr < prev {
                        direction = .credit
                    } else if curr > prev {
                        direction = .debit
                    } else {
                        direction = inferDirectionFromNarration(lower)
                    }
                } else {
                    if curr > prev {
                        direction = .credit
                    } else if curr < prev {
                        direction = .debit
                    } else {
                        direction = inferDirectionFromNarration(lower)
                    }
                }
            } else {
                direction = inferDirectionFromNarration(lower)
            }

            if let curr = currentBalance {
                if firstTransactionRunningBalance == nil {
                    firstTransactionRunningBalance = curr
                }
                lastTransactionRunningBalance = curr
                previousRunningBalance = curr
            }

            let channel = detectChannel(lower)
            let category = detectCategory(lower, direction: direction, channel: channel, selfHints: knownSelfAccountHints)
            let merchant = extractMerchant(from: bodyAfterDate)

            transactions.append(
                ExtractedBankTransaction(
                    date: block.date,
                    narration: block.text,
                    merchantOrCounterparty: merchant,
                    amountNative: txAmount,
                    direction: direction,
                    channel: channel,
                    spendCategory: category,
                    isExcludedFromSpend: direction == .credit || category.isDefaultExcludedFromSpend
                )
            )
        }

        // Only fall back to running balance if the header/summary did not provide a non-zero closing balance
        if closingBalance == nil || closingBalance == 0 {
            let runningFallback = isReverseChronological ? firstTransactionRunningBalance : lastTransactionRunningBalance
            if let runningFallback, runningFallback > 0 || closingBalance == nil {
                closingBalance = runningFallback
            }
        }

        let totals = extractSummaryTotals(from: lines)
        let totalsTieOut: Bool = {
            guard let o = openingBalance, let c = closingBalance, let d = totals.debit, let cr = totals.credit else { return false }
            return abs(o + cr - d - c) <= 1
        }()

        return BankStatementExtractionResult(
            institution: institution,
            openingBalanceNative: openingBalance,
            closingBalanceNative: closingBalance,
            statementMonth: transactions.first?.date ?? Date(),
            transactions: transactions,
            usedOnDeviceAI: false,
            statementDebitTotalNative: totalsTieOut ? totals.debit : nil,
            statementCreditTotalNative: totalsTieOut ? totals.credit : nil
        )
    }

    // MARK: - Section Filtering

    /// Strips Fixed Deposit, Term Deposit, and Recurring Deposit sections from multi-section bank statements
    /// so FD/TD principal, payouts, and summaries are not mixed into savings/checking cashflow.
    public static func excludingFixedAndTermDepositSections(from text: String) -> String {
        let lines = text.components(separatedBy: .newlines)
        var keptLines: [String] = []
        var inExcludedSection = false
        let parser = BankStatementHeuristicParser()

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let lower = trimmed.lowercased()

            let isHeaderCandidate = !trimmed.isEmpty
                && parser.matchLeadingDate(in: trimmed) == nil
                && parser.extractDecimalTokens(from: trimmed).isEmpty

            if isHeaderCandidate {
                if isExcludedDepositSectionHeader(lower) {
                    inExcludedSection = true
                    continue
                }
                if isSavingsOrCheckingSectionHeader(lower) {
                    inExcludedSection = false
                }
            }

            if !inExcludedSection {
                keptLines.append(line)
            }
        }

        return keptLines.joined(separator: "\n")
    }

    private static func isExcludedDepositSectionHeader(_ lower: String) -> Bool {
        // Avoid matching transaction narrations like "FD INTEREST CREDIT"
        if lower.contains("interest") || lower.contains("narration") || lower.contains("particulars") {
            return false
        }
        let depositKeywords = [
            "fixed deposit", "fixed deposits",
            "term deposit", "term deposits",
            "recurring deposit", "recurring deposits",
            "deposit accounts", "fd/rd"
        ]
        return depositKeywords.contains { lower.contains($0) }
    }

    private static func isSavingsOrCheckingSectionHeader(_ lower: String) -> Bool {
        let savingsKeywords = [
            "savings account", "saving account", "current account",
            "checking account", "transaction accounts"
        ]
        return savingsKeywords.contains { lower.contains($0) }
    }

    // MARK: - Header / Summary Balance Extraction

    private func extractHeaderBalances(from lines: [String]) -> (opening: Decimal?, closing: Decimal?) {
        let openingLabels = [
            "opening balance", "opening bal", "open bal", "op. bal", "op bal",
            "beginning balance", "previous balance", "balance b/f", "bal b/f", "brought forward"
        ]
        let closingLabels = [
            "closing balance", "closing bal", "close bal", "cl. bal", "cl bal",
            "ending balance", "available balance", "closing ledger balance",
            "statement balance", "balance c/f", "bal c/f", "carried forward"
        ]

        var openingBalance: Decimal? = nil
        var closingBalance: Decimal? = nil

        for (idx, line) in lines.enumerated() {
            let lower = line.lowercased()
            if isTransactionTableHeader(lower) {
                continue
            }

            let openingMatch = firstMatchedRange(in: lower, labels: openingLabels)
            let closingMatch = firstMatchedRange(in: lower, labels: closingLabels)

            // Columnar summary header: both Opening and Closing labels on the same line,
            // with values 1-3 lines below (skipping wrapped header lines like "(INR) Withdrawals (INR)")
            if let _ = openingMatch, let _ = closingMatch, extractDecimalTokens(from: line).isEmpty {
                let lookaheadEnd = min(idx + 3, lines.count - 1)
                if idx + 1 <= lookaheadEnd {
                    var matchedSummaryRow = false
                    for j in (idx + 1)...lookaheadEnd {
                        if matchLeadingDate(in: lines[j]) != nil { break }
                        let rowTokens = extractDecimalTokens(from: lines[j])
                        if rowTokens.count >= 2 {
                            if openingBalance == nil { openingBalance = rowTokens.first }
                            if closingBalance == nil || closingBalance == 0 { closingBalance = rowTokens.last }
                            matchedSummaryRow = true
                            break
                        }
                    }
                    if matchedSummaryRow { continue }
                }
            }

            // ICICI / Yes Bank style: first table row is "<date> B/F <balance>"
            if openingBalance == nil, openingMatch == nil, isBroughtForwardRow(lower),
               let amt = extractDecimalTokens(from: line).last {
                openingBalance = amt
                continue
            }

            if openingBalance == nil, let range = openingMatch {
                let afterLabel = String(line[range.upperBound...])
                let next = Array(lines.dropFirst(idx + 1).prefix(3))
                if let amt = extractBalanceAmount(from: afterLabel, fullLine: openingMatch != nil && closingMatch != nil ? nil : line, nextLines: next) {
                    openingBalance = amt
                }
            }

            if closingBalance == nil || closingBalance == 0, let range = closingMatch {
                let afterLabel = String(line[range.upperBound...])
                let next = Array(lines.dropFirst(idx + 1).prefix(3))
                if let amt = extractBalanceAmount(from: afterLabel, fullLine: openingMatch != nil && closingMatch != nil ? nil : line, nextLines: next) {
                    if closingBalance == nil || amt > 0 {
                        closingBalance = amt
                    }
                }
            }
        }

        return (openingBalance, closingBalance)
    }

    private func isFooterOrSummaryBoundary(_ lower: String) -> Bool {
        if lower == "summary" || lower.hasPrefix("summary ") || lower.contains("statement summary") || lower.contains("account summary") {
            return true
        }
        if lower.hasPrefix("page ") || lower.contains("end of statement") || lower.contains("computer generated") {
            return true
        }
        if lower.contains("opening balance") && lower.contains("closing balance") {
            return true
        }
        // A standalone closing-balance line ends the table; never fold it into the last transaction.
        if ["closing balance", "closing bal", "ending balance"].contains(where: lower.hasPrefix)
            || lower.hasPrefix("your closing balance") {
            return true
        }
        // Per-page totals ("Total: deposits withdrawals balance") end the table on that page.
        if lower.hasPrefix("total:") || lower.hasPrefix("total ") && extractDecimalTokens(from: lower).count >= 2 {
            return true
        }
        if lower.hasPrefix("total withdrawal") || lower.hasPrefix("total sweep") {
            return true
        }
        return false
    }

    /// Reads "Total Withdrawals : X Total Deposits: Y" (Yes) or "Debit Amount\nX ... Credit Amount\nY" (HDFC).
    private func extractSummaryTotals(from lines: [String]) -> (debit: Decimal?, credit: Decimal?) {
        let debitLabels = ["total withdrawals", "total debits", "debit amount", "total debit amount"]
        let creditLabels = ["total deposits", "total credits", "credit amount", "total credit amount"]
        var debit: Decimal?
        var credit: Decimal?
        for (idx, line) in lines.enumerated() {
            let lower = line.lowercased()
            if debit == nil, let range = firstMatchedRange(in: lower, labels: debitLabels) {
                debit = amountAfterLabel(range, in: line, nextLine: lines[safe: idx + 1])
            }
            if credit == nil, let range = firstMatchedRange(in: lower, labels: creditLabels) {
                credit = amountAfterLabel(range, in: line, nextLine: lines[safe: idx + 1])
            }
        }
        return (debit, credit)
    }

    private func amountAfterLabel(_ range: Range<String.Index>, in line: String, nextLine: String?) -> Decimal? {
        // `range` indexes the lowercased line.
        let afterLabel = String(line.lowercased()[range.upperBound...])
        if let amt = extractDecimalTokens(from: afterLabel).first { return amt }
        if let nextLine, matchLeadingDate(in: nextLine) == nil,
           extractDecimalTokens(from: nextLine).count == 1 {
            return extractDecimalTokens(from: nextLine).first
        }
        return nil
    }

    private func isBroughtForwardRow(_ lower: String) -> Bool {
        lower.range(of: #"(^|\s)b/f(\s|$)"#, options: .regularExpression) != nil
    }

    private func isTransactionTableHeader(_ lower: String) -> Bool {
        let hasDate = lower.contains("date")
        let hasTxColumn = lower.contains("narration") || lower.contains("particulars")
            || lower.contains("description") || lower.contains("withdrawal")
            || lower.contains("deposit") || lower.contains("debit") || lower.contains("credit")
        return hasDate && hasTxColumn
    }

    private func firstMatchedRange(in lower: String, labels: [String]) -> Range<String.Index>? {
        for label in labels {
            if let range = lower.range(of: label) {
                return range
            }
        }
        return nil
    }

    private func extractBalanceAmount(from afterLabel: String, fullLine: String?, nextLines: [String]) -> Decimal? {
        // 1. Prefer strict decimal amounts (e.g. 72,750.08) to avoid matching counts like "000" or "002"
        if let amt = extractDecimalTokens(from: afterLabel).first {
            return amt
        }
        if let fullLine, let amt = extractDecimalTokens(from: fullLine).first {
            return amt
        }
        for nextLine in nextLines {
            if matchLeadingDate(in: nextLine) != nil { break }
            if let amt = extractDecimalTokens(from: nextLine).first {
                return amt
            }
        }

        // 2. Fallback to flexible numeric tokens only if no strict decimal amount was found
        if let amt = extractFlexibleBalanceTokens(from: afterLabel).first {
            return amt
        }
        if let fullLine, let amt = extractFlexibleBalanceTokens(from: fullLine).first {
            return amt
        }
        for nextLine in nextLines {
            if matchLeadingDate(in: nextLine) != nil { break }
            if let amt = extractFlexibleBalanceTokens(from: nextLine).first {
                return amt
            }
        }
        return nil
    }

    private func extractFlexibleBalanceTokens(from text: String) -> [Decimal] {
        let strict = extractDecimalTokens(from: text)
        if !strict.isEmpty {
            return strict
        }
        // Fallback for labeled balance lines where amounts may omit ".00" (e.g., "INR 5,00,000" or "500000")
        let strippedDates = text.replacingOccurrences(
            of: #"\b\d{1,2}[/-](?:\d{1,2}|[A-Za-z]{3})[/-]\d{2,4}\b"#,
            with: " ",
            options: .regularExpression
        )
        let pattern = #"(?<![\d.])\d[\d,]*(?:\.\d{1,2})?(?!\d)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let matches = regex.matches(in: strippedDates, range: NSRange(strippedDates.startIndex..., in: strippedDates))
        return matches.compactMap { match in
            guard let range = Range(match.range, in: strippedDates) else { return nil }
            let raw = String(strippedDates[range])
            let cleaned = raw.replacingOccurrences(of: ",", with: "")
            return Decimal(string: cleaned)
        }
    }

    // MARK: - Date & Amount Helpers

    private func matchLeadingDate(in line: String) -> (Date, Int)? {
        // Matches: 05/11/2026, 05-11-2026, 05-Nov-2026, 05 Nov 2026, 2026-11-05, 05/11/26, 05 Nov 26
        let patterns: [(regex: String, formats: [String])] = [
            (#"^\d{4}-\d{2}-\d{2}\b"#, ["yyyy-MM-dd"]),
            (#"^\d{1,2}[/-][A-Za-z]{3}[/-]\d{2,4}\b"#, ["dd-MMM-yyyy", "dd/MMM/yyyy", "dd-MMM-yy", "dd/MMM/yy"]),
            (#"^\d{1,2}\s+[A-Za-z]{3}\s+\d{2,4}\b"#, ["dd MMM yyyy", "dd MMM yy"]),
            (#"^\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b"#, ["dd/MM/yyyy", "dd-MM-yyyy", "dd/MM/yy", "dd-MM-yy"])
        ]

        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")

        for entry in patterns {
            if let range = line.range(of: entry.regex, options: .regularExpression) {
                let candidate = String(line[range])
                for fmt in entry.formats {
                    df.dateFormat = fmt
                    if let parsed = df.date(from: candidate) {
                        return (parsed, line.distance(from: line.startIndex, to: range.upperBound))
                    }
                }
            }
        }
        return nil
    }

    private func extractDecimalTokens(from text: String) -> [Decimal] {
        // Matches Indian & Western formatted numbers with 2 decimal places, e.g., 1,24,500.00 or 540.00
        let pattern = #"(?<![\d.])\d[\d,]*\.\d{2}(?!\d)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        return matches.compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let cleaned = text[range].replacingOccurrences(of: ",", with: "")
            return Decimal(string: cleaned)
        }
    }

    // MARK: - Classification Helpers

    private func inferDirectionFromNarration(_ lower: String) -> TransactionDirection {
        // Never mistake "credit card" for an inflow credit
        let sanitized = lower.replacingOccurrences(of: "credit card", with: "cc_card")
        if sanitized.contains(" cr ") || sanitized.hasSuffix(" cr") || sanitized.contains("(cr)") ||
            sanitized.contains("interest") || sanitized.contains("dividend") ||
            sanitized.contains("refund") || sanitized.contains("cashback") ||
            sanitized.contains("salary") || sanitized.contains("neft cr") ||
            sanitized.contains("imps cr") || sanitized.contains("upi/cr") {
            return .credit
        }
        return .debit
    }

    private func detectInstitution(in lines: [String]) -> String {
        let sample = lines.prefix(15).joined(separator: " ").uppercased()
        if sample.contains("IDFC") { return "IDFC First Bank" }
        let banks = ["HDFC", "ICICI", "SBI", "AXIS", "KOTAK", "INDUSIND", "YES BANK", "CHASE", "SCHWAB", "BANK OF AMERICA", "CITI"]
        for bank in banks where sample.contains(bank) {
            return "\(bank.capitalized) Bank"
        }
        return "Savings Bank"
    }

    private func detectChannel(_ lower: String) -> PaymentChannel {
        if lower.contains("upi") { return .upi }
        if lower.contains("cred") || lower.contains("credit card") || lower.contains("cc bill") || lower.contains("card payment") {
            return .creditCardBill
        }
        if lower.contains("neft") || lower.contains("imps") || lower.contains("rtgs") { return .neftImpsRtgs }
        if lower.contains("atm") || lower.contains("pos ") || lower.contains("debit card") { return .atmDebitCard }
        if lower.contains("ach") || lower.contains("wire") { return .achWire }
        if lower.contains("interest") || lower.contains("dividend") { return .interestDividend }
        return .other
    }

    private func detectCategory(
        _ lower: String,
        direction: TransactionDirection,
        channel: PaymentChannel,
        selfHints: [String]
    ) -> SpendCategory {
        if direction == .credit { return .incomeInflow }

        for hint in selfHints where !hint.isEmpty && lower.contains(hint.lowercased()) {
            return .selfTransfer
        }
        if lower.contains("own a/c") || lower.contains("self transfer") || lower.contains("internal transfer") {
            return .selfTransfer
        }
        if lower.contains("zerodha") || lower.contains("groww") || lower.contains("kuvera") || lower.contains("cams") || lower.contains("indmoney") || lower.contains("ppf") || lower.contains("nps") || lower.contains("sip") || lower.contains("fixed deposit") || lower.contains("term deposit") || lower.contains("recurring deposit") || lower.contains("fd creation") || lower.contains("td creation") {
            return .investmentTransfer
        }
        if channel == .creditCardBill || lower.contains("cred") || (lower.contains("billdesk") && lower.contains("card")) {
            return .creditCardBill
        }
        if lower.contains("swiggy") || lower.contains("zomato") || lower.contains("blinkit") || lower.contains("zepto") || lower.contains("bigbasket") || lower.contains("restaurant") || lower.contains("cafe") {
            return .foodDining
        }
        if lower.contains("rent") || lower.contains("bescom") || lower.contains("electricity") || lower.contains("airtel") || lower.contains("jio") || lower.contains("broadband") || lower.contains("maintenance") {
            return .housingUtilities
        }
        if lower.contains("uber") || lower.contains("ola") || lower.contains("irctc") || lower.contains("indigo") || lower.contains("makemytrip") || lower.contains("airbnb") || lower.contains("hotel") {
            return .travelLeisure
        }
        if lower.contains("apollo") || lower.contains("pharma") || lower.contains("1mg") || lower.contains("hospital") || lower.contains("clinic") || lower.contains("insurance") {
            return .healthMedical
        }
        if lower.contains("amazon") || lower.contains("flipkart") || lower.contains("myntra") {
            return .shopping
        }
        if channel == .upi {
            return .upiEveryday
        }
        return .otherSpend
    }

    private func extractMerchant(from bodyAfterDate: String) -> String {
        // Strip leading value date if present (e.g. "05 Nov 2026 ...")
        var cleaned = bodyAfterDate.trimmingCharacters(in: .whitespacesAndNewlines)
        if let (_, len) = matchLeadingDate(in: cleaned) {
            cleaned = String(cleaned.dropFirst(len)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let withoutAmounts = cleaned
            .replacingOccurrences(of: #"(?<![\d.])\d[\d,]*\.\d{2}(?!\d)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let parts = withoutAmounts
            .split(whereSeparator: { $0 == "/" || $0 == "-" })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { $0.count > 2 && Int($0) == nil }

        if parts.first?.uppercased() == "UPI", parts.count > 1 {
            return parts[1]
        }
        return parts.first ?? String(withoutAmounts.prefix(36))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
