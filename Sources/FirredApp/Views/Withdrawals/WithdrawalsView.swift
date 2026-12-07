import SwiftUI
import FirredCore

public struct WithdrawalsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    @State private var isPresentingAddSheet = false
    @State private var isPresentingImportSheet = false
    @State private var importPreselectedAccountId: UUID? = nil
    @State private var editingRecord: WithdrawalRecord? = nil
    @State private var selectedSection: WithdrawalsSection = .ledger

    private enum WithdrawalsSection: String, CaseIterable, Identifiable {
        case ledger = "Ledger & Check-In"
        case patterns = "Spending Patterns"
        var id: String { rawValue }
    }

    public init() {}

    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df
    }()

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Withdrawal Ledger")
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Track every decumulation draw by source account and tax wrapper")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }

                    Spacer()

                    Picker("", selection: $selectedSection) {
                        ForEach(WithdrawalsSection.allCases) { sec in
                            Text(sec.rawValue).tag(sec)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 260)

                    Button(action: {
                        importPreselectedAccountId = nil
                        isPresentingImportSheet = true
                    }) {
                        Label("Upload Bank Statement", systemImage: "doc.text.viewfinder")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.accentColor)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)

                    Button(action: { isPresentingAddSheet = true }) {
                        Label("Log Withdrawal", systemImage: "plus.circle")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .insetPanel()
                    }
                    .buttonStyle(.plain)
                }

                // Actual CWR & Monthly Budget Pace Strip
                HStack(spacing: 14) {
                    metricTile(
                        title: "Actual CWR (vs \(store.formatPercent(store.profile.targetSWRPercent)) SWR)",
                        value: store.formatPercent(store.currentWithdrawalRate),
                        subtitle: "Annualized spend: \(store.formatCompactMoney(store.annualizedActualSpendBase))",
                        accent: store.currentWithdrawalRate <= store.profile.targetSWRPercent ? ThemeTokens.emeraldAccent : ThemeTokens.amberAccent
                    )
                    metricTile(
                        title: "This Month Spend",
                        value: store.formatCompactMoney(store.currentMonthSpendBase),
                        subtitle: "Monthly budget: \(store.formatCompactMoney(store.monthlyBaselineSpendingBase))",
                        accent: store.currentMonthSpendBase <= store.monthlyBaselineSpendingBase || store.monthlyBaselineSpendingBase == 0 ? ThemeTokens.emeraldAccent : ThemeTokens.roseAccent
                    )
                    metricTile(
                        title: "YTD Burn vs Safe Cap",
                        value: store.formatCompactMoney(store.ytdBurnBase),
                        subtitle: "Safe annual cap: \(store.formatCompactMoney(store.safeSpendingLimitBase))",
                        accent: theme.textPrimary
                    )
                }

                if selectedSection == .patterns {
                    SpendingPatternsView()
                } else {
                    if !store.savingsAccounts.isEmpty {
                        monthlyCheckInCard(theme: theme)
                    }

                    if store.withdrawals.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.up.right.circle")
                            .font(.system(size: 32))
                            .foregroundStyle(theme.textSecondary)
                        Text("No withdrawals logged yet")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Only withdrawals you log through Firred will appear here and persist locally.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                            .multilineTextAlignment(.center)
                        Button(action: { isPresentingAddSheet = true }) {
                            Text("Log First Withdrawal")
                                .font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(40)
                    .tactile3DCard()
                } else {
                    VStack(spacing: 10) {
                        ForEach(store.withdrawals) { record in
                            // Portfolio withdrawals are derived from imported statements on every import; not hand-edited.
                            let isDerived = record.sourceKind == .portfolioWithdrawal
                            WithdrawalRow(
                                date: dateFormatter.string(from: record.date),
                                account: record.sourceAccountName,
                                category: record.category.isEmpty ? record.expenseType.rawValue : record.category,
                                notes: record.notes,
                                amount: "-\(store.formatMoney(record.amountNative, in: record.currency))",
                                onEdit: isDerived ? nil : {
                                    editingRecord = record
                                },
                                onDelete: isDerived ? nil : {
                                    store.deleteWithdrawal(id: record.id)
                                }
                            )
                        }
                    }
                }
                }
            }
            .padding(28)
        }
        .sheet(isPresented: $isPresentingAddSheet) {
            WithdrawalEditorSheet(record: nil)
        }
        .sheet(isPresented: $isPresentingImportSheet) {
            BankStatementImportSheet(preselectedAccountId: importPreselectedAccountId)
        }
        .sheet(item: $editingRecord) { record in
            WithdrawalEditorSheet(record: record)
        }
    }

    @ViewBuilder
    private func metricTile(title: String, value: String, subtitle: String, accent: Color) -> some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
            Text(value)
                .font(.system(size: 20, weight: .black, design: .monospaced))
                .foregroundStyle(accent)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .tactile3DCard()
    }

    @ViewBuilder
    private func monthlyCheckInCard(theme: TactileTheme) -> some View {
        let cal = Calendar.current
        let nowComps = cal.dateComponents([.year, .month], from: Date())
        let importedIds = Set(
            store.statementImports
                .filter { cal.dateComponents([.year, .month], from: $0.statementMonth) == nowComps }
                .map { $0.accountId }
        )

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Monthly Savings Check-In (\(Date().formatted(.dateTime.month(.wide).year())))", systemImage: "calendar.badge.checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(importedIds.count)/\(store.savingsAccounts.count) statements uploaded")
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                ForEach(store.savingsAccounts) { acc in
                    let isDone = importedIds.contains(acc.id)
                    HStack(spacing: 8) {
                        Image(systemName: isDone ? "checkmark.circle.fill" : "circle.dashed")
                            .foregroundStyle(isDone ? ThemeTokens.emeraldAccent : ThemeTokens.amberAccent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(acc.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)
                            Text(store.formatCompactMoney(acc.totalBalanceNative, in: acc.nativeCurrency))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(theme.textSecondary)
                        }
                        Spacer()
                        Button(isDone ? "Re-upload" : "Upload") {
                            importPreselectedAccountId = acc.id
                            isPresentingImportSheet = true
                        }
                        .font(.system(size: 11, weight: .bold))
                        .buttonStyle(.bordered)
                    }
                    .padding(10)
                    .insetPanel()
                }
            }
        }
        .padding(16)
        .tactile3DCard()
    }
}

public struct WithdrawalRow: View {
    public let date: String
    public let account: String
    public let category: String
    public let notes: String
    public let amount: String
    public let onEdit: (() -> Void)?
    public let onDelete: (() -> Void)?
    @Environment(\.colorScheme) var colorScheme

    public init(
        date: String,
        account: String,
        category: String,
        notes: String = "",
        amount: String,
        onEdit: (() -> Void)? = nil,
        onDelete: (() -> Void)? = nil
    ) {
        self.date = date
        self.account = account
        self.category = category
        self.notes = notes
        self.amount = amount
        self.onEdit = onEdit
        self.onDelete = onDelete
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(account)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                HStack(spacing: 6) {
                    Text(date)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    if !notes.isEmpty {
                        Text("• \(notes)")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            Text(category)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .insetPanel()

            Text(amount)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(Color.red)
                .frame(width: 130, alignment: .trailing)

            if onEdit != nil || onDelete != nil {
                HStack(spacing: 6) {
                    if let onEdit {
                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(theme.textSecondary)
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Edit withdrawal")
                    }

                    if let onDelete {
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ThemeTokens.roseAccent)
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Delete withdrawal")
                    }
                }
            }
        }
        .padding(16)
        .tactile3DCard()
    }
}

private struct WithdrawalEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store

    let existingRecord: WithdrawalRecord?

    @State private var date: Date
    @State private var amountText: String
    @State private var currency: CurrencyCode
    @State private var selectedAccountId: UUID?
    @State private var customAccountName: String
    @State private var expenseType: ExpenseType
    @State private var category: String
    @State private var notes: String

    init(record: WithdrawalRecord?) {
        self.existingRecord = record
        _date = State(initialValue: record?.date ?? Date())
        _amountText = State(initialValue: record.map { NSDecimalNumber(decimal: $0.amountNative).stringValue } ?? "")
        _currency = State(initialValue: record?.currency ?? .inr)
        _selectedAccountId = State(initialValue: record?.sourceAccountId)
        _customAccountName = State(initialValue: record?.sourceAccountName ?? "")
        _expenseType = State(initialValue: record?.expenseType ?? .essentialBaseline)
        _category = State(initialValue: record?.category ?? "Essential Living")
        _notes = State(initialValue: record?.notes ?? "")
    }

    private var parsedAmount: Decimal? {
        let cleaned = amountText
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Decimal(string: cleaned), value > 0 else { return nil }
        return value
    }

    private var resolvedAccountName: String {
        if let accountId = selectedAccountId,
           let account = store.accounts.first(where: { $0.id == accountId }) {
            return account.name
        }
        return customAccountName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        parsedAmount != nil && !resolvedAccountName.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(existingRecord == nil ? "Log Withdrawal" : "Edit Withdrawal")
                .font(.system(size: 18, weight: .black))

            Form {
                DatePicker("Date", selection: $date, displayedComponents: .date)

                if !store.accounts.isEmpty {
                    Picker("Source Account", selection: $selectedAccountId) {
                        Text("Custom / Other").tag(UUID?.none)
                        ForEach(store.accounts) { account in
                            Text("\(account.name) (\(account.nativeCurrency.rawValue))")
                                .tag(Optional(account.id))
                        }
                    }
                    .onChange(of: selectedAccountId) { _, newId in
                        if let id = newId, let account = store.accounts.first(where: { $0.id == id }) {
                            currency = account.nativeCurrency
                        }
                    }
                }

                if selectedAccountId == nil || store.accounts.isEmpty {
                    TextField("Source Account Name", text: $customAccountName)
                }

                HStack {
                    TextField("Amount", text: $amountText)
                    Picker("Currency", selection: $currency) {
                        ForEach(CurrencyCode.allCases) { code in
                            Text(code.rawValue).tag(code)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 90)
                }

                Picker("Expense Type", selection: $expenseType) {
                    ForEach(ExpenseType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }

                TextField("Category", text: $category)
                TextField("Notes (optional)", text: $notes)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                Button(existingRecord == nil ? "Add Entry" : "Save Changes") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(width: 480)
        .onAppear {
            if existingRecord == nil {
                currency = store.baseCurrency
                if let firstAccount = store.accounts.first {
                    selectedAccountId = firstAccount.id
                    currency = firstAccount.nativeCurrency
                }
            } else if let existingId = existingRecord?.sourceAccountId,
                      !store.accounts.contains(where: { $0.id == existingId }) {
                selectedAccountId = nil
            }
        }
    }

    private func save() {
        guard let amount = parsedAmount else { return }
        let matchedAccount = selectedAccountId.flatMap { id in
            store.accounts.first(where: { $0.id == id })
        }

        let baseAmount = store.converter.convert(
            amount: amount,
            from: currency,
            to: store.profile.baseCurrency
        )

        let record = WithdrawalRecord(
            id: existingRecord?.id ?? UUID(),
            date: date,
            amountNative: amount,
            currency: currency,
            amountInBaseCurrency: baseAmount,
            sourceAccountId: matchedAccount?.id ?? existingRecord?.sourceAccountId ?? UUID(),
            sourceAccountName: resolvedAccountName,
            sourceJurisdiction: matchedAccount?.jurisdiction ?? existingRecord?.sourceJurisdiction ?? store.profile.homeCountry,
            expenseType: expenseType,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        if existingRecord == nil {
            store.addWithdrawal(record)
        } else {
            store.updateWithdrawal(record)
        }
        dismiss()
    }
}
