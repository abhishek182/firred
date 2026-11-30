import SwiftUI
import FirredCore

public struct AccountsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    @State private var isPresentingAddAccount = false
    @State private var editingAccount: Account? = nil
    @State private var accountToDelete: Account? = nil

    public init() {}

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Accounts & Balances")
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Multi-currency portfolio split across jurisdictions & tax wrappers")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    Spacer()
                    Button(action: { isPresentingAddAccount = true }) {
                        Label("Add Account", systemImage: "plus.circle.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.accentColor)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }

                if store.accounts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 36))
                            .foregroundStyle(theme.textSecondary)
                        Text("No accounts added yet")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Import statements via Onboarding or add an account balance manually.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                        Button(action: { isPresentingAddAccount = true }) {
                            Text("Add First Account")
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
                    VStack(spacing: 12) {
                        ForEach(store.accounts) { account in
                            AccountRowView(
                                account: account,
                                formattedBalance: store.formatMoney(account.totalBalanceNative, in: account.nativeCurrency),
                                onEdit: {
                                    editingAccount = account
                                },
                                onDelete: {
                                    accountToDelete = account
                                }
                            )
                        }
                    }
                }
            }
            .padding(28)
        }
        .sheet(isPresented: $isPresentingAddAccount) {
            AccountEditorSheet(account: nil)
        }
        .sheet(item: $editingAccount) { account in
            AccountEditorSheet(account: account)
        }
        .alert(
            "Delete Account?",
            isPresented: Binding(
                get: { accountToDelete != nil },
                set: { if !$0 { accountToDelete = nil } }
            ),
            presenting: accountToDelete
        ) { account in
            Button("Delete", role: .destructive) {
                store.deleteAccount(id: account.id)
                accountToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                accountToDelete = nil
            }
        } message: { account in
            Text("This will remove \"\(account.name)\" from your portfolio.")
        }
    }
}

public struct AccountRowView: View {
    public let account: Account
    public let formattedBalance: String
    public let onEdit: () -> Void
    public let onDelete: () -> Void

    @Environment(\.colorScheme) var colorScheme

    public init(
        account: Account,
        formattedBalance: String,
        onEdit: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.account = account
        self.formattedBalance = formattedBalance
        self.onEdit = onEdit
        self.onDelete = onDelete
    }

    private var subtitleText: String {
        let jurisdiction = "\(account.jurisdiction.displayName) (\(account.jurisdiction.rawValue))"
        let type = account.primaryCategory.displayName
        if account.institution.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "\(jurisdiction) • \(type)"
        }
        return "\(account.institution) • \(jurisdiction) • \(type)"
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(account.name)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Text(subtitleText)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onEdit)

            Spacer()

            Text("Tier \(account.liquidityTier.rawValue) (\(account.liquidityTier.label))")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .insetPanel()

            Text(formattedBalance)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 140, alignment: .trailing)

            HStack(spacing: 6) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .padding(6)
                        .insetPanel()
                }
                .buttonStyle(.plain)
                .help("Edit account")

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ThemeTokens.roseAccent)
                        .padding(6)
                        .insetPanel()
                }
                .buttonStyle(.plain)
                .help("Delete account")
            }
        }
        .padding(16)
        .tactile3DCard()
    }
}

private struct AccountEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store

    let existingAccount: Account?

    @State private var name: String
    @State private var institution: String
    @State private var balanceText: String
    @State private var jurisdiction: CountryJurisdiction
    @State private var nativeCurrency: CurrencyCode
    @State private var primaryCategory: InstrumentCategory
    @State private var liquidityTier: LiquidityTier
    @State private var isLiquidForFIRE: Bool

    init(account: Account?) {
        self.existingAccount = account
        _name = State(initialValue: account?.name ?? "")
        _institution = State(initialValue: account?.institution ?? "")
        _balanceText = State(
            initialValue: account.map { NSDecimalNumber(decimal: $0.totalBalanceNative).stringValue } ?? ""
        )
        _jurisdiction = State(initialValue: account?.jurisdiction ?? .india)
        _nativeCurrency = State(initialValue: account?.nativeCurrency ?? .inr)
        _primaryCategory = State(initialValue: account?.primaryCategory ?? .inDirectEquity)
        _liquidityTier = State(initialValue: account?.liquidityTier ?? .standardT3)
        _isLiquidForFIRE = State(initialValue: account?.isLiquidForFIRE ?? true)
    }

    private var parsedBalance: Decimal? {
        let cleaned = balanceText
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Decimal(string: cleaned), value >= 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedName.isEmpty && parsedBalance != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(existingAccount == nil ? "Add Account" : "Edit Account")
                .font(.system(size: 18, weight: .black))

            Form {
                TextField("Account Name (e.g. Zerodha Holdings, INDmoney US)", text: $name)
                TextField("Institution (optional)", text: $institution)

                TextField("Current Value / Balance", text: $balanceText, prompt: Text("e.g. 150000"))

                Picker("Currency", selection: $nativeCurrency) {
                    ForEach(CurrencyCode.allCases) { code in
                        Text("\(code.rawValue) (\(code.symbol))").tag(code)
                    }
                }

                Picker("Jurisdiction", selection: $jurisdiction) {
                    ForEach(CountryJurisdiction.allCases) { item in
                        Text("\(item.flagEmoji) \(item.displayName)").tag(item)
                    }
                }

                Picker("Category", selection: $primaryCategory) {
                    ForEach(InstrumentCategory.allCases) { category in
                        Text(category.displayName).tag(category)
                    }
                }

                Picker("Liquidity Tier", selection: $liquidityTier) {
                    ForEach(LiquidityTier.allCases) { tier in
                        Text("Tier \(tier.rawValue): \(tier.label)").tag(tier)
                    }
                }
                .onChange(of: liquidityTier) { _, newTier in
                    isLiquidForFIRE = newTier.isImmediatelyRealizable
                }

                Toggle("Liquid for FIRE decumulation", isOn: $isLiquidForFIRE)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                Button(existingAccount == nil ? "Add Account" : "Save Changes") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(width: 480)
        .onAppear {
            if existingAccount == nil {
                jurisdiction = store.profile.homeCountry
                nativeCurrency = store.baseCurrency
            }
        }
    }

    private func save() {
        guard let balance = parsedBalance else { return }

        let account = Account(
            id: existingAccount?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            institution: institution.trimmingCharacters(in: .whitespacesAndNewlines),
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            primaryCategory: primaryCategory,
            liquidityTier: liquidityTier,
            isLiquidForFIRE: isLiquidForFIRE,
            holdings: existingAccount?.holdings ?? [],
            manualBalanceNative: balance
        )

        if existingAccount == nil {
            store.addAccount(account)
        } else {
            store.updateAccount(account)
        }
        dismiss()
    }
}
