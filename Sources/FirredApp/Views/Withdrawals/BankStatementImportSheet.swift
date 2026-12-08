import SwiftUI
import UniformTypeIdentifiers
import FirredCore

public struct BankStatementImportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store

    public let preselectedAccountId: UUID?

    @State private var selectedAccountId: UUID?
    @State private var selectedFileURL: URL?
    @State private var pdfPassword: String = ""
    @State private var needsPassword: Bool = false
    @State private var errorMessage: String?
    @State private var isParsing: Bool = false

    @State private var extractionResult: BankStatementExtractionResult?
    @State private var editableTransactions: [ExtractedBankTransaction] = []
    @State private var closingBalanceText: String = ""
    @State private var openingBalanceText: String = ""
    @State private var statementMonth: Date = Date()

    private let pdfExtractor = PDFTextExtractor()
    private let gemmaExtractor = GemmaBankStatementExtractorImpl()

    public init(preselectedAccountId: UUID? = nil) {
        self.preselectedAccountId = preselectedAccountId
    }

    private var candidateAccounts: [Account] {
        let savings = store.savingsAccounts
        return savings.isEmpty ? store.accounts : savings
    }

    /// The account the user opened the sheet for, if any. The sheet then imports into it without asking again.
    private var preselectedAccount: Account? {
        guard let id = preselectedAccountId else { return nil }
        return store.accounts.first { $0.id == id }
    }

    private var selectedAccount: Account? {
        guard let id = selectedAccountId else { return nil }
        return store.accounts.first { $0.id == id }
    }

    private var totalTrueSpendNative: Decimal {
        editableTransactions
            .filter { $0.direction == .debit && !$0.isExcludedFromSpend }
            .reduce(Decimal.zero) { $0 + $1.amountNative }
    }

    private var totalExcludedNative: Decimal {
        editableTransactions
            .filter { $0.direction == .debit && $0.isExcludedFromSpend }
            .reduce(Decimal.zero) { $0 + $1.amountNative }
    }

    /// The extraction as currently edited: user balances and rows, plus the statement's own summary totals.
    private var editedResult: BankStatementExtractionResult {
        BankStatementExtractionResult(
            openingBalanceNative: Decimal(string: openingBalanceText.replacingOccurrences(of: ",", with: "")),
            closingBalanceNative: Decimal(string: closingBalanceText.replacingOccurrences(of: ",", with: "")),
            transactions: editableTransactions,
            statementDebitTotalNative: extractionResult?.statementDebitTotalNative,
            statementCreditTotalNative: extractionResult?.statementCreditTotalNative
        )
    }

    private var totalInflowsNative: Decimal {
        editableTransactions
            .filter { $0.direction == .credit }
            .reduce(Decimal.zero) { $0 + $1.amountNative }
    }

    private var currency: CurrencyCode {
        selectedAccount?.nativeCurrency ?? store.baseCurrency
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FirredSpacing.l) {
            VStack(alignment: .leading, spacing: FirredSpacing.xs) {
                Text("Import Bank Statement")
                    .font(.title3.weight(.bold))
                Text("Gemma reads the statement on this Mac, sets self-transfers aside, and updates the balance.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Form {
                statementSection
                if extractionResult != nil {
                    balancesSection
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)

            if extractionResult != nil {
                summaryRow
                reconciliationWarning
                transactionList
            }

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save & Update Balance") { commitImport() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(extractionResult == nil || selectedAccount == nil)
            }
        }
        .padding(FirredSpacing.xl)
        .frame(width: extractionResult == nil ? 520 : 760)
        .onAppear {
            selectedAccountId = preselectedAccountId ?? candidateAccounts.first?.id
        }
    }

    // MARK: - Sections

    private var statementSection: some View {
        Section {
            if let preselected = preselectedAccount {
                LabeledContent("Account", value: "\(preselected.name) (\(preselected.nativeCurrency.rawValue))")
            } else {
                Picker("Account", selection: $selectedAccountId) {
                    ForEach(candidateAccounts) { account in
                        Text("\(account.name) (\(account.nativeCurrency.rawValue))")
                            .tag(Optional(account.id))
                    }
                }
                .disabled(isParsing)
            }

            LabeledContent("Statement") {
                HStack(spacing: FirredSpacing.s) {
                    if let selectedFileURL {
                        Label(selectedFileURL.lastPathComponent, systemImage: "doc")
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(.secondary)
                    }
                    Button(selectedFileURL == nil ? "Choose File…" : "Change…", action: pickFile)
                        .disabled(isParsing || selectedAccount == nil)
                }
            }

            if needsPassword {
                LabeledContent("PDF Password") {
                    HStack(spacing: FirredSpacing.s) {
                        SecureField("PDF Password", text: $pdfPassword, prompt: Text("Not stored"))
                            .labelsHidden()
                            .frame(maxWidth: 200)
                            .onSubmit { Task { await parseSelectedFile() } }
                        Button("Unlock") { Task { await parseSelectedFile() } }
                            .disabled(pdfPassword.isEmpty || isParsing)
                    }
                }
            }

            if isParsing {
                HStack(spacing: FirredSpacing.s) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Reading transactions and spotting self-transfers…")
                        .foregroundStyle(.secondary)
                }
            }

            if let errorMessage {
                HStack(spacing: FirredSpacing.s) {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(StatusTone.negative.color)
                        .fixedSize(horizontal: false, vertical: true)
                    if !needsPassword && selectedFileURL != nil && !isParsing {
                        Spacer()
                        Button("Try Again") { Task { await parseSelectedFile() } }
                    }
                }
            }
        } footer: {
            if extractionResult == nil && !isParsing && errorMessage == nil {
                Text("A monthly PDF or CSV statement. It never leaves this Mac.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var balancesSection: some View {
        Section("Statement Details") {
            DatePicker("Month", selection: $statementMonth, displayedComponents: .date)
            TextField("Opening Balance (\(currency.rawValue))", text: $openingBalanceText)
                .monospacedDigit()
            TextField("Closing Balance (\(currency.rawValue))", text: $closingBalanceText)
                .monospacedDigit()
        }
    }

    private var summaryRow: some View {
        HStack(alignment: .top, spacing: FirredSpacing.xl) {
            summaryValue(
                "Spending",
                store.formatMoney(totalTrueSpendNative, in: currency),
                tone: .negative,
                help: "Money spent this month, excluding transfers to your own accounts and investments"
            )
            summaryValue(
                "Set Aside",
                store.formatMoney(totalExcludedNative, in: currency),
                tone: .neutral,
                help: "Self-transfers and investments, not counted as spending"
            )
            summaryValue(
                "Money In",
                store.formatMoney(totalInflowsNative, in: currency),
                tone: .positive,
                help: "Credits to the account this month"
            )
            summaryValue(
                "Total Out",
                editedResult.totalOutflowNative.map { store.formatMoney($0, in: currency) } ?? "—",
                tone: nil,
                help: "All money that left the account this period, from the statement summary or from rows that tie out to the balances"
            )
            Spacer(minLength: 0)
        }
        .firredCard(padding: FirredSpacing.m)
    }

    @ViewBuilder
    private var reconciliationWarning: some View {
        if let gap = editedResult.reconciliationGap, !editedResult.reconciles() {
            Label(
                "Rows are off from the balances by \(store.formatMoney(abs(gap), in: currency)), so some were missed and Spending is incomplete. Total Out is still reliable when the statement prints its own totals.",
                systemImage: "exclamationmark.triangle.fill"
            )
            .font(.callout)
            .foregroundStyle(StatusTone.caution.color)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var transactionList: some View {
        VStack(alignment: .leading, spacing: FirredSpacing.s) {
            HStack {
                Text("Transactions")
                    .font(.headline)
                Text("\(editableTransactions.count)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Spacer()
                Text("Tick a row to leave it out of spending.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach($editableTransactions) { $tx in
                        if tx.id != editableTransactions.first?.id { Divider() }
                        transactionRow($tx)
                    }
                }
            }
            .frame(height: 280)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5)
            )
        }
    }

    private func transactionRow(_ tx: Binding<ExtractedBankTransaction>) -> some View {
        let value = tx.wrappedValue
        let isCredit = value.direction == .credit
        let amountColor: Color = isCredit
            ? StatusTone.positive.color
            : (value.isExcludedFromSpend ? .secondary : .primary)

        return HStack(spacing: FirredSpacing.m) {
            Toggle("Leave out of spending", isOn: tx.isExcludedFromSpend)
                .toggleStyle(.checkbox)
                .labelsHidden()
                .help("Leave self-transfers and investments out of spending")

            VStack(alignment: .leading, spacing: 2) {
                Text(value.merchantOrCounterparty)
                    .foregroundStyle(value.isExcludedFromSpend ? .secondary : .primary)
                    .lineLimit(1)
                Text("\(value.date.formatted(date: .abbreviated, time: .omitted)) · \(value.channel.displayName)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: FirredSpacing.s)

            Picker("Category", selection: tx.spendCategory) {
                ForEach(SpendCategory.allCases) { cat in
                    Text(cat.displayName).tag(cat)
                }
            }
            .labelsHidden()
            .frame(width: 170)
            .onChange(of: value.spendCategory) { _, newCat in
                tx.wrappedValue.isExcludedFromSpend = isCredit || newCat.isDefaultExcludedFromSpend
            }

            Text((isCredit ? "+" : "−") + store.formatMoney(value.amountNative, in: currency))
                .monospacedDigit()
                .foregroundStyle(amountColor)
                .frame(width: 120, alignment: .trailing)
        }
        .padding(.horizontal, FirredSpacing.m)
        .padding(.vertical, FirredSpacing.s)
    }

    private func summaryValue(_ title: String, _ value: String, tone: StatusTone?, help: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tone?.color ?? .primary)
        }
        .help(help)
    }

    private func pickFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf, .commaSeparatedText, .plainText]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            selectedFileURL = url
            extractionResult = nil
            needsPassword = false
            errorMessage = nil
            Task { await parseSelectedFile() }
        }
    }

    private func parseSelectedFile() async {
        guard let url = selectedFileURL, let account = selectedAccount else { return }
        isParsing = true
        errorMessage = nil
        openingBalanceText = ""
        closingBalanceText = ""

        do {
            let ext = url.pathExtension.lowercased()
            let rawText: String
            if ext == "pdf" {
                rawText = try pdfExtractor.extractText(from: url, password: pdfPassword.isEmpty ? nil : pdfPassword)
            } else {
                let data = try Data(contentsOf: url)
                guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
                    throw StatementParseError.unreadableFile("Could not read text from \(url.lastPathComponent)")
                }
                rawText = text
            }

            needsPassword = false
            let selfHints = store.savingsAccounts
                .filter { $0.id != account.id }
                .flatMap { [$0.name, $0.institution] }

            let result = try await gemmaExtractor.extractBankStatement(
                from: rawText,
                currency: account.nativeCurrency,
                knownSelfAccountHints: selfHints
            )

            extractionResult = result
            editableTransactions = result.transactions
            statementMonth = StatementCheckIn.statementMonth(
                transactionDates: result.transactions.map(\.date),
                fallback: result.statementMonth
            )
            if let closing = result.closingBalanceNative {
                closingBalanceText = NSDecimalNumber(decimal: closing).stringValue
            }
            if let opening = result.openingBalanceNative {
                openingBalanceText = NSDecimalNumber(decimal: opening).stringValue
            }
        } catch StatementParseError.passwordProtected(let msg) {
            needsPassword = true
            errorMessage = msg
        } catch StatementParseError.invalidPassword(let msg) {
            needsPassword = true
            errorMessage = msg
        } catch {
            errorMessage = error.localizedDescription
        }

        isParsing = false
    }

    private func commitImport() {
        guard let accountId = selectedAccountId else { return }
        let cleanedClosing = closingBalanceText.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        let closingDecimal = Decimal(string: cleanedClosing)
        let cleanedOpening = openingBalanceText.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        let openingDecimal = Decimal(string: cleanedOpening)

        store.commitBankStatementImport(
            accountId: accountId,
            closingBalanceNative: closingDecimal,
            openingBalanceNative: openingDecimal,
            statementMonth: statementMonth,
            fileName: selectedFileURL?.lastPathComponent ?? "statement.pdf",
            extractedTransactions: editableTransactions
        )
        dismiss()
    }
}
