import Foundation

/// What a bank transaction means for household cashflow once it is seen next to the user's other accounts.
public enum CashflowRole: String, Codable, Sendable, CaseIterable, Identifiable {
    /// Debit that leaves the household: real spending.
    case spend = "SPEND"
    /// Money moved between two of the user's own accounts. Cancels out.
    case ownTransfer = "OWN_TRANSFER"
    /// Debit into the portfolio: SIP, broker pay-in, FD creation.
    case investment = "INVESTMENT"
    /// Credit out of the portfolio: MF redemption, broker payout, FD maturity. Feeds the withdrawal ledger.
    case portfolioWithdrawal = "PORTFOLIO_WITHDRAWAL"
    case dividend = "DIVIDEND"
    case interest = "INTEREST"
    /// Any other credit: refunds, income, gifts, unmatched transfers from people.
    case otherInflow = "OTHER_INFLOW"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .spend: return "Spend"
        case .ownTransfer: return "Own Transfer"
        case .investment: return "Investment"
        case .portfolioWithdrawal: return "Portfolio Withdrawal"
        case .dividend: return "Dividend"
        case .interest: return "Interest"
        case .otherInflow: return "Other Inflow"
        }
    }

    /// True for debit roles that are not spending.
    public var isNonSpendOutflow: Bool { self == .ownTransfer || self == .investment }
}

/// A debit in one account paired with the matching credit in another of the user's accounts.
public struct TransferMatch: Sendable, Equatable {
    public var debitId: UUID
    public var creditId: UUID
    public var dayGap: Int
    /// Both narrations carry the same bank reference number (UPI RRN, IMPS ref, UTR).
    public var referenceMatched: Bool

    public init(debitId: UUID, creditId: UUID, dayGap: Int, referenceMatched: Bool) {
        self.debitId = debitId
        self.creditId = creditId
        self.dayGap = dayGap
        self.referenceMatched = referenceMatched
    }
}

/// Classification of a set of transactions across all the user's accounts.
public struct CashflowClassification: Sendable, Equatable {
    public var roles: [UUID: CashflowRole]
    public var matches: [TransferMatch]
    /// Own-transfer legs whose other side was not found (e.g. that account's statement isn't imported).
    public var unmatchedOwnTransferIds: Set<UUID>

    public init(roles: [UUID: CashflowRole] = [:], matches: [TransferMatch] = [], unmatchedOwnTransferIds: Set<UUID> = []) {
        self.roles = roles
        self.matches = matches
        self.unmatchedOwnTransferIds = unmatchedOwnTransferIds
    }

    public func role(of id: UUID) -> CashflowRole? { roles[id] }

    public func counterpart(of id: UUID) -> UUID? {
        for m in matches {
            if m.debitId == id { return m.creditId }
            if m.creditId == id { return m.debitId }
        }
        return nil
    }
}

/// Pairs transfers between the user's own accounts by amount and date, then tags every other row
/// as spend, investment, portfolio withdrawal, dividend, interest or other inflow.
///
/// Pairing rules: different accounts, same currency, identical amount, dates within `dateWindowDays`.
/// A shared reference number always qualifies. Without one, both legs must look like bank transfers
/// (not card bills, dividends, interest or portfolio flows) and either side must carry a self hint
/// or the amount must be at least `unhintedMinimumAmount`, so small everyday UPI amounts don't pair by chance.
public struct TransferMatcher: Sendable {
    public var dateWindowDays: Int
    public var unhintedMinimumAmount: Decimal
    /// Lowercased substrings that mark a narration as the user's own account (their name, account nicknames).
    public var selfHints: [String]
    /// Extra counterparties whose credits are portfolio withdrawals (e.g. a bond issuer or P2P platform).
    public var portfolioHints: [String]

    public init(
        dateWindowDays: Int = 3,
        unhintedMinimumAmount: Decimal = 10_000,
        selfHints: [String] = [],
        portfolioHints: [String] = []
    ) {
        self.dateWindowDays = dateWindowDays
        self.unhintedMinimumAmount = unhintedMinimumAmount
        self.selfHints = selfHints.map { $0.lowercased() }.filter { $0.count >= 3 }
        self.portfolioHints = portfolioHints.map { $0.lowercased() }.filter { !$0.isEmpty }
    }

    public func classify(_ transactions: [BankTransaction]) -> CashflowClassification {
        var result = CashflowClassification()

        // Unpaired role first, so pairing can skip rows that are clearly dividends, card bills, etc.
        var baseRole: [UUID: CashflowRole] = [:]
        for tx in transactions { baseRole[tx.id] = unpairedRole(for: tx) }

        let matches = pairTransfers(transactions, baseRole: baseRole)
        result.matches = matches
        let paired = Set(matches.flatMap { [$0.debitId, $0.creditId] })

        for tx in transactions {
            if paired.contains(tx.id) {
                result.roles[tx.id] = .ownTransfer
            } else {
                let role = baseRole[tx.id] ?? .otherInflow
                result.roles[tx.id] = role
                if role == .ownTransfer { result.unmatchedOwnTransferIds.insert(tx.id) }
            }
        }
        return result
    }

    // MARK: - Pairing

    private func pairTransfers(_ transactions: [BankTransaction], baseRole: [UUID: CashflowRole]) -> [TransferMatch] {
        let debits = transactions.filter { $0.direction == .debit }
        let credits = transactions.filter { $0.direction == .credit }
        let refs = Dictionary(uniqueKeysWithValues: transactions.map { ($0.id, Self.referenceTokens(in: $0.narration)) })
        let cal = Calendar(identifier: .gregorian)

        struct Candidate { let debit: UUID; let credit: UUID; let gap: Int; let refMatch: Bool; let score: Int }
        var candidates: [Candidate] = []

        for d in debits {
            for c in credits where c.accountId != d.accountId && c.currency == d.currency && c.amountNative == d.amountNative {
                let gap = cal.dateComponents([.day], from: cal.startOfDay(for: d.date), to: cal.startOfDay(for: c.date)).day ?? .max
                guard abs(gap) <= dateWindowDays else { continue }

                let refMatch = !(refs[d.id] ?? []).isDisjoint(with: refs[c.id] ?? [])
                if !refMatch {
                    guard isTransferEligible(d, role: baseRole[d.id]), isTransferEligible(c, role: baseRole[c.id]) else { continue }
                    let hinted = hasSelfHint(d) || hasSelfHint(c)
                    guard hinted || d.amountNative >= unhintedMinimumAmount else { continue }
                }
                // Lower is better: a reference match beats everything, then same-day, then credit after debit.
                let score = (refMatch ? 0 : 1000) + abs(gap) * 10 + (gap < 0 ? 5 : 0)
                candidates.append(Candidate(debit: d.id, credit: c.id, gap: gap, refMatch: refMatch, score: score))
            }
        }

        candidates.sort { $0.score < $1.score }
        var usedDebits = Set<UUID>(), usedCredits = Set<UUID>()
        var matches: [TransferMatch] = []
        for cand in candidates where !usedDebits.contains(cand.debit) && !usedCredits.contains(cand.credit) {
            usedDebits.insert(cand.debit)
            usedCredits.insert(cand.credit)
            matches.append(TransferMatch(debitId: cand.debit, creditId: cand.credit, dayGap: cand.gap, referenceMatched: cand.refMatch))
        }
        return matches
    }

    private func isTransferEligible(_ tx: BankTransaction, role: CashflowRole?) -> Bool {
        switch role {
        case .spend, .ownTransfer, .otherInflow: break
        default: return false
        }
        if tx.direction == .debit, tx.spendCategory == .creditCardBill || tx.channel == .creditCardBill { return false }
        return tx.channel != .atmDebitCard && tx.channel != .interestDividend
    }

    private func hasSelfHint(_ tx: BankTransaction) -> Bool {
        let lower = tx.narration.lowercased()
        return selfHints.contains { lower.contains($0) }
    }

    /// Reference numbers banks print on both legs: 10+ digit runs (UPI RRN, IMPS ref) and long alphanumeric UTRs.
    static func referenceTokens(in narration: String) -> Set<String> {
        let separators = CharacterSet.alphanumerics.inverted
        var tokens = Set<String>()
        for raw in narration.uppercased().components(separatedBy: separators) where raw.count >= 10 {
            let digits = raw.filter(\.isNumber)
            if digits.count == raw.count {
                tokens.insert(raw)
            } else if raw.count >= 14, digits.count >= 8 {
                tokens.insert(raw)
            }
            // A UTR glued to text ("UTR123456789012") still shares its digit run.
            for run in raw.split(whereSeparator: { !$0.isNumber }) where run.count >= 10 {
                tokens.insert(String(run))
            }
        }
        return tokens
    }

    // MARK: - Unpaired classification

    func unpairedRole(for tx: BankTransaction) -> CashflowRole {
        let lower = " " + tx.narration.lowercased() + " "
        return tx.direction == .credit ? creditRole(lower, tx: tx) : debitRole(lower, tx: tx)
    }

    private func creditRole(_ lower: String, tx: BankTransaction) -> CashflowRole {
        if Self.containsAny(lower, Self.interestTerms) { return .interest }
        if Self.containsAny(lower, Self.dividendTerms) { return .dividend }
        let isMandateCredit = Self.containsAny(lower, Self.mandateTerms)
        let isPortfolio = Self.containsAny(lower, Self.portfolioCreditTerms) || Self.containsAny(lower, portfolioHints)
        // AMCs pay IDCW through ACH/NACH; redemptions arrive as direct credits. Companies pay dividends via ACH too.
        if isMandateCredit && !Self.containsAny(lower, Self.redemptionTerms) { return .dividend }
        if isPortfolio { return .portfolioWithdrawal }
        if hasSelfHint(tx) || Self.containsAny(lower, Self.selfTransferTerms) { return .ownTransfer }
        return .otherInflow
    }

    private func debitRole(_ lower: String, tx: BankTransaction) -> CashflowRole {
        if tx.spendCategory == .investmentTransfer || Self.containsAny(lower, Self.investmentDebitTerms) { return .investment }
        if tx.spendCategory == .selfTransfer || hasSelfHint(tx) || Self.containsAny(lower, Self.selfTransferTerms) { return .ownTransfer }
        return .spend
    }

    private static func containsAny(_ text: String, _ terms: [String]) -> Bool {
        terms.contains { text.contains($0) }
    }

    private static let interestTerms = [
        "interest", " int.pd", " int pd", " int.cr", " int cr ", "sb int", "int.coll", "fd int", "td int", "credit int"
    ]
    private static let dividendTerms = ["dividend", "idcw", " div ", "div/", "intdiv", "int div", " divd", "interim"]
    private static let mandateTerms = [" ach/", " ach ", "nach", " ecs", " cms/", " cms "]
    private static let redemptionTerms = ["redemption", "redeem", " red ", "/red/", "repurchase", "maturity"]
    private static let selfTransferTerms = ["own a/c", "self transfer", "internal transfer", "to self", "from self", "ib funds transfer"]

    private static let brokerTerms = [
        "zerodha", "groww", "upstox", "indmoney", "kuvera", "angel one", "angelone", "icicisec", "icici securities",
        "hdfc securities", "kotak securities", "paytm money", "5paisa", "broking", "iccl", "nsccl", "bse star"
    ]
    private static let amcTerms = [
        "mutual fund", " mf ", "mf/", "cams", "kfin", "karvy", "nippon", "ppfas", "parag parikh", "mirae", "icici pru",
        "uti amc", "uti mf", "aditya birla sun", "dsp ", "quant mf", "motilal", "axis mf", "sbi mf", "hdfc mf", "kotak mf",
        "tata mf", "edelweiss", "navi mf", "franklin", "asset management", " amc"
    ]
    private static let depositTerms = [
        "maturity", "fd closure", "td closure", "fd close", "td close", "premature", "rd closure", "deposit closure", "fd proceeds"
    ]
    private static let portfolioCreditTerms = brokerTerms + amcTerms + depositTerms + ["redemption", "redeem"]
    private static let investmentDebitTerms = brokerTerms + amcTerms + [
        " sip ", "sip/", "fd creation", "td creation", "new fd", "fd booking", "fd open", "td open", "new td", "fixed deposit", "term deposit", "recurring deposit", "ppf", "nps"
    ]
}
