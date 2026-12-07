import Foundation

/// One account's statement for one month, as the cashflow calculator needs it.
public struct AccountMonthStatement: Sendable, Equatable {
    public var accountId: UUID
    public var month: Date
    public var openingBalanceNative: Decimal?
    public var closingBalanceNative: Decimal?
    /// Credit total printed on the statement, used instead of the row sum when rows are unreliable.
    public var statedCreditTotalNative: Decimal?

    public init(
        accountId: UUID,
        month: Date,
        openingBalanceNative: Decimal? = nil,
        closingBalanceNative: Decimal? = nil,
        statedCreditTotalNative: Decimal? = nil
    ) {
        self.accountId = accountId
        self.month = month
        self.openingBalanceNative = openingBalanceNative
        self.closingBalanceNative = closingBalanceNative
        self.statedCreditTotalNative = statedCreditTotalNative
    }
}

/// Spend and cashflow breakdown for one account in one month, in the account's native currency.
public struct AccountMonthCashflow: Sendable, Equatable {
    public enum Method: String, Sendable, Equatable {
        /// opening + inflows − closing − non-spend outflows
        case balanceDelta
        /// Balances missing: sum of debit rows tagged as spend.
        case rowSum
    }

    public var accountId: UUID
    public var month: Date
    public var method: Method
    public var spendNative: Decimal
    public var inflowsByRole: [CashflowRole: Decimal]
    public var outflowsByRole: [CashflowRole: Decimal]

    public var totalInflowNative: Decimal { inflowsByRole.values.reduce(0, +) }
    public func inflow(_ role: CashflowRole) -> Decimal { inflowsByRole[role] ?? 0 }
    public func outflow(_ role: CashflowRole) -> Decimal { outflowsByRole[role] ?? 0 }
}

/// Money that crossed from the portfolio into a spending account. These rows drive the withdrawal ledger and CWR.
public struct PortfolioBoundaryFlow: Sendable, Equatable, Identifiable {
    public var id: UUID { transactionId }
    public var transactionId: UUID
    public var accountId: UUID
    public var date: Date
    public var amountNative: Decimal
    public var currency: CurrencyCode
    public var narration: String
}

/// Monthly spend per spending account = opening + inflows − closing − (own transfers out + investments out).
///
/// Transfers between the user's accounts cancel: the receiving account's inflow is offset by its higher closing
/// balance, and the sending account's debit is removed as a non-spend outflow. Any debit the parser missed still
/// lands in spend, because the balance delta does not depend on rows.
public struct MonthlyCashflowCalculator: Sendable {
    public init() {}

    public func cashflow(
        for statement: AccountMonthStatement,
        transactions: [BankTransaction],
        classification: CashflowClassification
    ) -> AccountMonthCashflow {
        var inflows: [CashflowRole: Decimal] = [:]
        var outflows: [CashflowRole: Decimal] = [:]
        var spendRows: Decimal = 0

        for tx in transactions where tx.accountId == statement.accountId {
            let role = classification.role(of: tx.id) ?? (tx.direction == .credit ? .otherInflow : .spend)
            if tx.direction == .credit {
                inflows[role, default: 0] += tx.amountNative
            } else {
                outflows[role, default: 0] += tx.amountNative
                if role == .spend { spendRows += tx.amountNative }
            }
        }

        // When the statement's own credit total differs from the rows, park the difference in other inflow
        // so the balance delta uses the stated total.
        if let stated = statement.statedCreditTotalNative {
            let rowCredits = inflows.values.reduce(0, +)
            if stated != rowCredits { inflows[.otherInflow, default: 0] += stated - rowCredits }
        }

        guard let opening = statement.openingBalanceNative, let closing = statement.closingBalanceNative else {
            return AccountMonthCashflow(
                accountId: statement.accountId, month: statement.month, method: .rowSum,
                spendNative: spendRows, inflowsByRole: inflows, outflowsByRole: outflows
            )
        }

        let totalInflow = inflows.values.reduce(0, +)
        let nonSpendOut = (outflows[.ownTransfer] ?? 0) + (outflows[.investment] ?? 0)
        let spend = opening + totalInflow - closing - nonSpendOut
        return AccountMonthCashflow(
            accountId: statement.accountId, month: statement.month, method: .balanceDelta,
            spendNative: spend, inflowsByRole: inflows, outflowsByRole: outflows
        )
    }

    /// Credits tagged as portfolio withdrawals, oldest first.
    public func portfolioWithdrawals(
        in transactions: [BankTransaction],
        classification: CashflowClassification
    ) -> [PortfolioBoundaryFlow] {
        transactions
            .filter { $0.direction == .credit && classification.role(of: $0.id) == .portfolioWithdrawal }
            .sorted { $0.date < $1.date }
            .map {
                PortfolioBoundaryFlow(
                    transactionId: $0.id, accountId: $0.accountId, date: $0.date,
                    amountNative: $0.amountNative, currency: $0.currency, narration: $0.narration
                )
            }
    }
}
