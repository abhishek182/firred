import SwiftUI
import FirredCore

public struct AccountsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    @State private var isPresentingAddAccount = false
    @State private var isPresentingAddRealEstate = false
    @State private var editingAccount: Account? = nil
    @State private var editingRealEstateAccount: Account? = nil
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
                        Text("What you own, where it is, and how quickly you can use it")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        Button(action: { isPresentingAddRealEstate = true }) {
                            Label("Add Real Estate", systemImage: "house.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)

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
                }

                if store.accounts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 36))
                            .foregroundStyle(theme.textSecondary)
                        Text("No accounts or assets added yet")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Import statements via Onboarding or add an account or real estate property manually.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                        HStack(spacing: 10) {
                            Button(action: { isPresentingAddAccount = true }) {
                                Text("Add First Account")
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .insetPanel()
                            }
                            .buttonStyle(.plain)

                            Button(action: { isPresentingAddRealEstate = true }) {
                                Label("Add Real Estate", systemImage: "house.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .insetPanel()
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(40)
                    .tactile3DCard()
                } else {
                    PortfolioSummaryCard()

                    VStack(spacing: 12) {
                        ForEach(store.accounts) { account in
                            AccountRowView(
                                account: account,
                                formattedBalance: store.formatMoney(account.totalBalanceNative, in: account.nativeCurrency),
                                onEdit: {
                                    if account.realEstateDetails != nil || account.primaryCategory == .realEstate {
                                        editingRealEstateAccount = account
                                    } else {
                                        editingAccount = account
                                    }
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
        .sheet(isPresented: $isPresentingAddRealEstate) {
            RealEstateEditorSheet(account: nil)
        }
        .sheet(item: $editingAccount) { account in
            AccountEditorSheet(account: account)
        }
        .sheet(item: $editingRealEstateAccount) { account in
            RealEstateEditorSheet(account: account)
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
        if let details = account.realEstateDetails {
            var parts = [details.propertyType.rawValue]
            let loc = details.location.trimmingCharacters(in: .whitespacesAndNewlines)
            if !loc.isEmpty {
                parts.append(loc)
            }
            parts.append(jurisdiction)
            if details.mortgageBalanceNative > 0 {
                parts.append(String(format: "LTV %.0f%%", details.loanToValuePercent))
            }
            if let yield = details.grossRentalYieldPercent {
                parts.append(String(format: "%.1f%% yield", yield))
            }
            return parts.joined(separator: " • ")
        }
        let type = account.primaryCategory.displayName
        if account.institution.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "\(jurisdiction) • \(type)"
        }
        return "\(account.institution) • \(jurisdiction) • \(type)"
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 12) {
            if let details = account.realEstateDetails {
                Image(systemName: details.propertyType.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: "8b5cf6"))
                    .frame(width: 28, height: 28)
                    .insetPanel()
            } else if account.primaryCategory == .realEstate {
                Image(systemName: "house.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: "8b5cf6"))
                    .frame(width: 28, height: 28)
                    .insetPanel()
            }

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

private struct RealEstateEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store

    let existingAccount: Account?

    @State private var name: String
    @State private var propertyType: RealEstatePropertyType
    @State private var location: String
    @State private var jurisdiction: CountryJurisdiction
    @State private var nativeCurrency: CurrencyCode
    @State private var marketValueText: String
    @State private var mortgageText: String
    @State private var purchasePriceText: String
    @State private var annualRentalText: String
    @State private var liquidityTier: LiquidityTier
    @State private var isLiquidForFIRE: Bool
    @State private var notes: String

    init(account: Account?) {
        self.existingAccount = account
        let details = account?.realEstateDetails
        _name = State(initialValue: account?.name ?? "")
        _propertyType = State(initialValue: details?.propertyType ?? .primaryResidence)
        _location = State(initialValue: details?.location ?? account?.institution ?? "")
        _jurisdiction = State(initialValue: account?.jurisdiction ?? .india)
        _nativeCurrency = State(initialValue: account?.nativeCurrency ?? .inr)

        let initialMarketValue = details?.estimatedMarketValueNative ?? account?.totalBalanceNative
        _marketValueText = State(
            initialValue: initialMarketValue.map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
        )
        _mortgageText = State(
            initialValue: details.flatMap { $0.mortgageBalanceNative > 0 ? NSDecimalNumber(decimal: $0.mortgageBalanceNative).stringValue : nil } ?? ""
        )
        _purchasePriceText = State(
            initialValue: details?.purchasePriceNative.map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
        )
        _annualRentalText = State(
            initialValue: details?.annualRentalIncomeNative.map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
        )
        _liquidityTier = State(initialValue: account?.liquidityTier ?? .locked)
        _isLiquidForFIRE = State(initialValue: account?.isLiquidForFIRE ?? false)
        _notes = State(initialValue: details?.notes ?? "")
    }

    private func parseDecimal(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Decimal(string: cleaned), value >= 0 else { return nil }
        return value
    }

    private var parsedMarketValue: Decimal? {
        parseDecimal(marketValueText)
    }

    private var parsedMortgage: Decimal? {
        let trimmed = mortgageText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return Decimal.zero }
        return parseDecimal(trimmed)
    }

    private var parsedPurchasePrice: Decimal? {
        let trimmed = purchasePriceText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        return parseDecimal(trimmed)
    }

    private var parsedAnnualRental: Decimal? {
        let trimmed = annualRentalText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        return parseDecimal(trimmed)
    }

    private var netEquityPreview: Decimal {
        guard let market = parsedMarketValue, let mortgage = parsedMortgage else { return Decimal.zero }
        return max(Decimal.zero, market - mortgage)
    }

    private var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let purchaseValid = purchasePriceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsedPurchasePrice != nil
        let rentalValid = annualRentalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsedAnnualRental != nil
        return !trimmedName.isEmpty && parsedMarketValue != nil && parsedMortgage != nil && purchaseValid && rentalValid
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: propertyType.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(hex: "8b5cf6"))
                Text(existingAccount == nil ? "Add Real Estate Asset" : "Edit Real Estate Asset")
                    .font(.system(size: 18, weight: .black))
            }

            Form {
                Section("Property Details") {
                    TextField("Property Name (e.g. Bengaluru Home, Austin Rental)", text: $name)
                    Picker("Property Type", selection: $propertyType) {
                        ForEach(RealEstatePropertyType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    TextField("Location / City (optional)", text: $location)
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
                }

                Section("Valuation & Debt") {
                    TextField("Estimated Market Value", text: $marketValueText, prompt: Text("e.g. 15000000"))
                    TextField("Outstanding Mortgage / Loan (optional)", text: $mortgageText, prompt: Text("0"))
                    TextField("Purchase Price / Cost Basis (optional)", text: $purchasePriceText, prompt: Text("e.g. 11000000"))
                    TextField("Annual Rental Income (optional)", text: $annualRentalText, prompt: Text("e.g. 480000"))
                }

                Section("FIRE Liquidity") {
                    Picker("Liquidity Tier", selection: $liquidityTier) {
                        ForEach(LiquidityTier.allCases) { tier in
                            Text("Tier \(tier.rawValue): \(tier.label)").tag(tier)
                        }
                    }
                    .onChange(of: liquidityTier) { _, newTier in
                        isLiquidForFIRE = newTier.isImmediatelyRealizable
                    }

                    Toggle("Include in liquid FIRE decumulation net worth", isOn: $isLiquidForFIRE)
                }

                Section("Notes") {
                    TextField("Notes (optional)", text: $notes)
                }
            }
            .formStyle(.grouped)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("NET EQUITY CONTRIBUTED TO NET WORTH")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Text(store.formatMoney(netEquityPreview, in: nativeCurrency))
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                }
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                Button(existingAccount == nil ? "Add Real Estate" : "Save Changes") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(width: 520)
        .onAppear {
            if existingAccount == nil {
                jurisdiction = store.profile.homeCountry
                nativeCurrency = store.baseCurrency
            }
        }
    }

    private func save() {
        guard let marketValue = parsedMarketValue, let mortgage = parsedMortgage else { return }

        let asset = RealEstateAsset(
            id: existingAccount?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            propertyType: propertyType,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            estimatedMarketValueNative: marketValue,
            mortgageBalanceNative: mortgage,
            purchasePriceNative: parsedPurchasePrice,
            annualRentalIncomeNative: parsedAnnualRental,
            liquidityTier: liquidityTier,
            isLiquidForFIRE: isLiquidForFIRE,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        let account = asset.toAccount()
        if existingAccount == nil {
            store.addAccount(account)
        } else {
            store.updateAccount(account)
        }
        dismiss()
    }
}

/// Net worth with two splits: how quickly the money can be used, and home vs. offshore.
private struct PortfolioSummaryCard: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        let home = store.profile.homeCountry
        let cash = store.balanceInBaseCurrency(forTier: .instant)
        let investments = store.balanceInBaseCurrency(forTier: .standardT3)
        let locked = store.balanceInBaseCurrency(forTier: .penaltyOrConditional)
            + store.balanceInBaseCurrency(forTier: .locked)

        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text("Net worth")
                    .font(.headline)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(store.formatMoney(store.totalNetWorthInBaseCurrency))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(theme.textPrimary)
            }

            SplitBar(
                title: "How quickly you can use it",
                segments: [
                    .init(label: "Cash", detail: "Available today", amount: cash, color: ThemeTokens.emeraldAccent),
                    .init(label: "Investments", detail: "Sell in 1 to 3 days", amount: investments, color: ThemeTokens.indigoAccent),
                    .init(label: "Locked", detail: "Penalty, maturity or age limit", amount: locked, color: Color.secondary)
                ]
            )

            SplitBar(
                title: "Where it is",
                segments: [
                    .init(label: "\(home.flagEmoji) \(home.displayName)", detail: nil, amount: store.domesticAssetsBase, color: ThemeTokens.amberAccent),
                    .init(label: "Offshore", detail: nil, amount: store.offshoreAssetsBase, color: ThemeTokens.cyanAccent)
                ]
            )
        }
        .padding(20)
        .tactile3DCard()
    }
}

private struct SplitBar: View {
    struct Segment: Identifiable {
        let label: String
        let detail: String?
        let amount: Decimal
        let color: Color
        var id: String { label }
    }

    @Environment(AppStore.self) private var store
    let title: String
    let segments: [Segment]

    private var total: Decimal { segments.reduce(Decimal.zero) { $0 + $1.amount } }

    private func fraction(_ amount: Decimal) -> Double {
        guard total > 0 else { return 0 }
        return NSDecimalNumber(decimal: amount / total).doubleValue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(segments) { seg in
                        Rectangle()
                            .fill(seg.color)
                            .frame(width: max(0, (geo.size.width - CGFloat(segments.count - 1) * 2) * CGFloat(fraction(seg.amount))))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 8)
            .accessibilityHidden(true)

            HStack(alignment: .top, spacing: 20) {
                ForEach(segments) { seg in
                    VStack(alignment: .leading, spacing: 2) {
                        Label {
                            Text(seg.label)
                        } icon: {
                            Circle().fill(seg.color).frame(width: 8, height: 8)
                        }
                        .font(.callout.weight(.semibold))
                        Text("\(store.formatCompactMoney(seg.amount)) · \(Int((fraction(seg.amount) * 100).rounded()))%")
                            .font(.callout)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        if let detail = seg.detail {
                            Text(detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
