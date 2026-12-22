import SwiftUI
import FirredCore

public struct WithdrawalsView: View {
    @Environment(AppStore.self) private var store

    @State private var isPresentingAddSheet = false
    @State private var importRequest: ImportRequest? = nil
    @State private var editingRecord: WithdrawalRecord? = nil
    @State private var recordToDelete: WithdrawalRecord? = nil
    @State private var selectedSection: WithdrawalsSection = .withdrawals

    /// Which import sheet to show. `accountId` is set when the user picked a specific account's Import button.
    private struct ImportRequest: Identifiable {
        let id = UUID()
        let accountId: UUID?
    }

    private enum WithdrawalsSection: String, CaseIterable, Identifiable {
        case withdrawals = "Withdrawals"
        case patterns = "Patterns"
        var id: String { rawValue }
    }

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FirredSpacing.l) {
                tiles

                if !store.savingsAccounts.isEmpty {
                    monthlyCheckInCard
                }

                Picker("Show", selection: $selectedSection) {
                    ForEach(WithdrawalsSection.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()

                if selectedSection == .patterns {
                    SpendingPatternsView()
                } else {
                    withdrawalList
                }
            }
            .firredPage()
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    importRequest = ImportRequest(accountId: nil)
                } label: {
                    Label("Import Bank Statement", systemImage: "square.and.arrow.down")
                }
                .help("Import a bank statement to update balances and spending")

                Button {
                    isPresentingAddSheet = true
                } label: {
                    Label("Log Withdrawal", systemImage: "plus")
                }
                .help("Log money you took out of your investments")
            }
        }
        .sheet(isPresented: $isPresentingAddSheet) {
            WithdrawalEditorSheet(record: nil)
        }
        .sheet(item: $importRequest) { request in
            BankStatementImportSheet(preselectedAccountId: request.accountId)
        }
        .sheet(item: $editingRecord) { record in
            WithdrawalEditorSheet(record: record)
        }
        .alert(
            "Delete Withdrawal?",
            isPresented: Binding(
                get: { recordToDelete != nil },
                set: { if !$0 { recordToDelete = nil } }
            ),
            presenting: recordToDelete
        ) { record in
            Button("Delete", role: .destructive) {
                store.deleteWithdrawal(id: record.id)
                recordToDelete = nil
            }
            Button("Cancel", role: .cancel) { recordToDelete = nil }
        } message: { record in
            Text("This removes the \(store.formatMoney(record.amountNative, in: record.currency)) withdrawal on \(record.date.formatted(date: .abbreviated, time: .omitted)).")
        }
    }

    // MARK: - Tiles

    private var tiles: some View {
        let ytd = store.ytdBurnBase
        let cap = store.safeSpendingLimitBase
        let ytdFraction: Double = cap > 0 ? NSDecimalNumber(decimal: ytd / cap).doubleValue : 0
        let month = store.currentMonthSpendBase
        let monthBudget = store.monthlyBaselineSpendingBase
        let monthFraction: Double = monthBudget > 0 ? NSDecimalNumber(decimal: month / monthBudget).doubleValue : 0

        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 220), spacing: FirredSpacing.l, alignment: .top)],
            alignment: .leading,
            spacing: FirredSpacing.l
        ) {
            StatTile(
                "Spent this year",
                value: store.formatMoney(ytd),
                caption: "of \(store.formatMoney(cap)) safe for the year",
                progress: ytdFraction,
                progressTone: ytdFraction > 1 ? .negative : .accent
            )
            StatTile(
                "This month",
                value: store.formatMoney(month),
                caption: monthBudget > 0 ? "of \(store.formatMoney(monthBudget)) monthly budget" : "No monthly budget set",
                progress: monthBudget > 0 ? monthFraction : nil,
                progressTone: monthFraction > 1 ? .negative : .accent
            )
            StatTile(
                "Withdrawal rate",
                value: store.formatPercent(store.currentWithdrawalRate, decimals: 1),
                caption: "\(store.formatMoney(store.annualizedActualSpendBase)) a year at this pace · target \(store.formatPercent(store.profile.targetSWRPercent, decimals: 1))",
                help: "Your yearly spending as a share of your investable money. Lower is safer."
            )
        }
    }

    // MARK: - Monthly check-in

    private var monthlyCheckInCard: some View {
        let importedIds = store.checkInImportedAccountIds

        return VStack(alignment: .leading, spacing: FirredSpacing.m) {
            SectionHeader(
                "\(store.checkInStatementMonth.formatted(.dateTime.month(.wide))) statements",
                subtitle: "\(importedIds.count) of \(store.savingsAccounts.count) imported"
            )

            ForEach(Array(store.savingsAccounts.enumerated()), id: \.element.id) { index, acc in
                let isDone = importedIds.contains(acc.id)
                if index > 0 { Divider() }
                HStack(spacing: FirredSpacing.m) {
                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle.dashed")
                        .foregroundStyle(isDone ? StatusTone.positive.color : Color.secondary)
                        .accessibilityLabel(isDone ? "Imported" : "Not imported yet")
                    VStack(alignment: .leading, spacing: 1) {
                        Text(acc.name).lineLimit(1)
                        Text(store.formatMoney(acc.totalBalanceNative, in: acc.nativeCurrency))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(isDone ? "Import Again" : "Import") {
                        importRequest = ImportRequest(accountId: acc.id)
                    }
                }
            }
        }
        .firredCard()
    }

    // MARK: - Withdrawals

    @ViewBuilder
    private var withdrawalList: some View {
        if store.withdrawals.isEmpty {
            ContentUnavailableView {
                Label("No withdrawals yet", systemImage: "arrow.up.right.circle")
            } description: {
                Text("Log money you take out of your investments, or import a bank statement to find transfers automatically.")
            } actions: {
                Button("Log Withdrawal") { isPresentingAddSheet = true }
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity)
            .firredCard()
        } else {
            VStack(spacing: 0) {
                ForEach(Array(store.withdrawals.enumerated()), id: \.element.id) { index, record in
                    // Portfolio withdrawals are derived from imported statements on every import; not hand-edited.
                    let isDerived = record.sourceKind == .portfolioWithdrawal
                    if index > 0 { Divider().padding(.leading, FirredSpacing.l) }
                    WithdrawalRow(
                        date: record.date.formatted(date: .abbreviated, time: .omitted),
                        account: record.sourceAccountName,
                        category: record.category.isEmpty ? record.expenseType.rawValue : record.category,
                        notes: record.notes,
                        amount: store.formatMoney(record.amountNative, in: record.currency),
                        onEdit: isDerived ? nil : { editingRecord = record },
                        onDelete: isDerived ? nil : { recordToDelete = record }
                    )
                }
            }
            .firredCard(padding: 0)
        }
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
        HStack(spacing: FirredSpacing.m) {
            Text(date)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)

            VStack(alignment: .leading, spacing: 1) {
                Text(category).font(.body.weight(.medium))
                Text(notes.isEmpty ? "From \(account)" : "From \(account) · \(notes)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: FirredSpacing.m)

            Text(amount)
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .frame(minWidth: 110, alignment: .trailing)

            if onEdit != nil || onDelete != nil {
                Menu {
                    if let onEdit { Button("Edit…", action: onEdit) }
                    if let onDelete {
                        Divider()
                        Button("Delete…", role: .destructive, action: onDelete)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Actions for \(category) on \(date)")
            } else {
                Image(systemName: "lock")
                    .foregroundStyle(.tertiary)
                    .frame(width: 22)
                    .help("Found in an imported statement. Re-import the statement to change it.")
            }
        }
        .padding(.horizontal, FirredSpacing.l)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { onEdit?() }
        .contextMenu {
            if let onEdit { Button("Edit…", action: onEdit) }
            if let onDelete { Button("Delete…", role: .destructive, action: onDelete) }
        }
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

        let base = store.profile.baseCurrency
        let baseAmount = existingRecord?.baseAmount(forEditedAmount: amount, currency: currency, base: base)
            ?? store.converter.convert(amount: amount, from: currency, to: base)

        let record = WithdrawalRecord(
            id: existingRecord?.id ?? UUID(),
            date: date,
            amountNative: amount,
            currency: currency,
            amountInBaseCurrency: baseAmount,
            recordedBaseCurrency: base,
            sourceAccountId: matchedAccount?.id ?? existingRecord?.sourceAccountId ?? UUID(),
            sourceAccountName: resolvedAccountName,
            sourceJurisdiction: matchedAccount?.jurisdiction ?? existingRecord?.sourceJurisdiction ?? store.profile.homeCountry,
            expenseType: expenseType,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sourceKind: existingRecord?.sourceKind ?? .manual,
            statementImportId: existingRecord?.statementImportId
        )

        if existingRecord == nil {
            store.addWithdrawal(record)
        } else {
            store.updateWithdrawal(record)
        }
        dismiss()
    }
}
