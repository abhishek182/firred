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

    public var body: some View {

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Import Savings Bank Statement")
                        .font(.system(size: 18, weight: .black))
                        .foregroundStyle(Color.primary)
                    Text("On-device Gemma parses encrypted PDFs/CSVs, filters self-transfers, and updates balances")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.secondary)
            }

            // Account & File Selection Bar
            HStack(spacing: 12) {
                Picker("Savings Account", selection: $selectedAccountId) {
                    ForEach(candidateAccounts) { account in
                        Text("\(account.name) (\(account.nativeCurrency.rawValue))")
                            .tag(Optional(account.id))
                    }
                }
                .frame(maxWidth: 280)

                Button(action: pickFile) {
                    Label(selectedFileURL?.lastPathComponent ?? "Choose PDF / CSV", systemImage: "doc.badge.plus")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
                }
                .buttonStyle(.plain)

                Spacer()

                if selectedFileURL != nil && extractionResult == nil {
                    Button(action: { Task { await parseSelectedFile() } }) {
                        Label(isParsing ? "Parsing..." : "Parse Statement", systemImage: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.accentColor)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .disabled(isParsing || selectedAccount == nil)
                }
            }

            // Password prompt when PDF is encrypted
            if needsPassword {
                HStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(StatusTone.caution.color)
                    SecureField("Enter PDF password (not stored)", text: $pdfPassword)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 260)
                    Button("Unlock & Parse") {
                        Task { await parseSelectedFile() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(pdfPassword.isEmpty || isParsing)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(StatusTone.negative.color)
            }

            if isParsing {
                HStack(spacing: 10) {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Extracting transactions & detecting self-transfers locally on-device...")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
                .padding(.vertical, 8)
            }

            if extractionResult != nil {
                // Balance & Summary Header
                let currency = selectedAccount?.nativeCurrency ?? store.baseCurrency
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Statement Month")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                        DatePicker("", selection: $statementMonth, displayedComponents: .date)
                            .labelsHidden()
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Opening Balance (\(currency.rawValue))")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                        TextField("Opening Balance", text: $openingBalanceText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 130)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Closing Balance (\(currency.rawValue))")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                        TextField("Closing Balance", text: $closingBalanceText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 130)
                    }

                    Spacer()

                    summaryPill(title: "True Spend", value: store.formatMoney(totalTrueSpendNative, in: currency), color: .red)
                    summaryPill(title: "Excluded Transfers", value: store.formatMoney(totalExcludedNative, in: currency), color: Color.secondary)
                    summaryPill(title: "Inflows", value: store.formatMoney(totalInflowsNative, in: currency), color: StatusTone.positive.color)
                    summaryPill(
                        title: "Total Outflow",
                        value: editedResult.totalOutflowNative.map { store.formatMoney($0, in: currency) } ?? "—",
                        color: Color.primary
                    )
                    .help("All money that left the account this period, from the statement summary or from rows that tie out to the balances")
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))

                if let gap = editedResult.reconciliationGap, !editedResult.reconciles() {
                    Label(
                        "Rows don't add up to the balances (off by \(store.formatMoney(abs(gap), in: currency))). Some rows were missed, so True Spend is incomplete. Total Outflow is still reliable when the statement prints its own totals.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                }

                // Editable Transaction List
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach($editableTransactions) { $tx in
                            HStack(spacing: 10) {
                                Toggle("Exclude", isOn: $tx.isExcludedFromSpend)
                                    .toggleStyle(.checkbox)
                                    .labelsHidden()
                                    .help("Exclude self-transfers or investments from spending/CWR")

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tx.merchantOrCounterparty)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(tx.isExcludedFromSpend ? Color.secondary : Color.primary)
                                        .lineLimit(1)
                                    Text("\(tx.date.formatted(date: .abbreviated, time: .omitted)) • \(tx.channel.displayName)")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Color.secondary)
                                }

                                Spacer()

                                Picker("", selection: $tx.spendCategory) {
                                    ForEach(SpendCategory.allCases) { cat in
                                        Text(cat.displayName).tag(cat)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 170)
                                .onChange(of: tx.spendCategory) { _, newCat in
                                    tx.isExcludedFromSpend = (tx.direction == .credit) || newCat.isDefaultExcludedFromSpend
                                }

                                Text((tx.direction == .credit ? "+" : "-") + store.formatMoney(tx.amountNative, in: currency))
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(tx.direction == .credit ? StatusTone.positive.color : (tx.isExcludedFromSpend ? Color.secondary : .red))
                                    .frame(width: 110, alignment: .trailing)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                            .cornerRadius(6)
                        }
                    }
                }
                .frame(minHeight: 240, maxHeight: 360)
            } else if !isParsing {
                VStack(spacing: 10) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 32))
                        .foregroundStyle(Color.secondary)
                    Text("Select a savings account and drop your monthly bank statement (PDF or CSV).")
                        .font(.callout)
                        .foregroundStyle(Color.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 200)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save & Update Balance") {
                    commitImport()
                }
                .buttonStyle(.borderedProminent)
                .disabled(extractionResult == nil || selectedAccount == nil)
            }
        }
        .padding(24)
        .frame(width: 780, height: 620)
        .onAppear {
            selectedAccountId = preselectedAccountId ?? candidateAccounts.first?.id
        }
    }

    @ViewBuilder
    private func summaryPill(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .black, design: .monospaced))
                .foregroundStyle(color)
        }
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
