import SwiftUI
import FirredCore

public struct AccountsView: View {
    @Environment(AppStore.self) private var store

    @State private var isPresentingAddAccount = false
    @State private var isPresentingAddRealEstate = false
    @State private var editingAccount: Account? = nil
    @State private var editingRealEstateAccount: Account? = nil
    @State private var accountToDelete: Account? = nil
    /// Groups the user has collapsed. Everything starts expanded.
    @State private var collapsedGroups: Set<AssetGroup> = []

    public init() {}

    private var summaries: [AssetGroupSummary] {
        AssetGroupSummary.summarize(store.accounts) { account in
            store.converter.convert(amount: account.totalBalanceNative, from: account.nativeCurrency, to: store.baseCurrency)
        }
    }

    public var body: some View {
        Group {
            if store.accounts.isEmpty {
                ContentUnavailableView {
                    Label("No accounts yet", systemImage: "wallet.pass")
                } description: {
                    Text("Add your bank, investment and retirement accounts, or a property, to see your net worth here.")
                } actions: {
                    Button("Add Account") { isPresentingAddAccount = true }
                        .buttonStyle(.borderedProminent)
                    Button("Add Property") { isPresentingAddRealEstate = true }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: FirredSpacing.xl) {
                        PortfolioSummaryCard(summaries: summaries)
                        groupList
                    }
                    .firredPage()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Account…") { isPresentingAddAccount = true }
                    Button("Property…") { isPresentingAddRealEstate = true }
                } label: {
                    Label("Add", systemImage: "plus")
                } primaryAction: {
                    isPresentingAddAccount = true
                }
                .help("Add an account, or choose Property from the menu")
            }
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

    private var groupList: some View {
        let allCollapsed = summaries.allSatisfy { collapsedGroups.contains($0.group) }
        let total = store.totalNetWorthInBaseCurrency

        return VStack(alignment: .leading, spacing: FirredSpacing.m) {
            SectionHeader("By category") {
                Button(allCollapsed ? "Expand All" : "Collapse All") {
                    withAnimation(.snappy) {
                        collapsedGroups = allCollapsed ? [] : Set(summaries.map(\.group))
                    }
                }
                .buttonStyle(.link)
            }

            ForEach(summaries) { summary in
                AssetGroupCard(
                    summary: summary,
                    share: total > 0 ? NSDecimalNumber(decimal: summary.totalBase / total).doubleValue : 0,
                    isExpanded: Binding(
                        get: { !collapsedGroups.contains(summary.group) },
                        set: { expanded in
                            withAnimation(.snappy) {
                                if expanded { collapsedGroups.remove(summary.group) } else { collapsedGroups.insert(summary.group) }
                            }
                        }
                    ),
                    onEdit: edit,
                    onDelete: { accountToDelete = $0 }
                )
            }
        }
    }

    private func edit(_ account: Account) {
        if account.realEstateDetails != nil || account.primaryCategory == .realEstate {
            editingRealEstateAccount = account
        } else {
            editingAccount = account
        }
    }
}

/// One collapsible category: icon, name, count, share of net worth, subtotal, then its accounts.
private struct AssetGroupCard: View {
    @Environment(AppStore.self) private var store
    let summary: AssetGroupSummary
    let share: Double
    @Binding var isExpanded: Bool
    let onEdit: (Account) -> Void
    let onDelete: (Account) -> Void

    private var countText: String {
        let n = summary.accounts.count
        if summary.group == .realEstate { return n == 1 ? "1 property · not counted for spending" : "\(n) properties · not counted for spending" }
        return n == 1 ? "1 account" : "\(n) accounts"
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: FirredSpacing.m) {
                    AssetGroupIcon(summary.group, size: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(summary.group.displayName).font(.headline)
                        Text(countText).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: FirredSpacing.m)
                    Text(share.formatted(.percent.precision(.fractionLength(1))))
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 48, alignment: .trailing)
                    Text(store.formatMoney(summary.totalBase))
                        .font(.headline)
                        .monospacedDigit()
                        .frame(minWidth: 110, alignment: .trailing)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.horizontal, FirredSpacing.l)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(summary.group.displayName), \(countText), \(store.formatMoney(summary.totalBase))")
            .accessibilityHint(isExpanded ? "Collapse" : "Expand")

            if isExpanded {
                ForEach(summary.accounts) { account in
                    Divider().padding(.leading, 64)
                    AccountRowView(
                        account: account,
                        formattedBalance: store.formatMoney(account.totalBalanceNative, in: account.nativeCurrency),
                        onEdit: { onEdit(account) },
                        onDelete: { onDelete(account) }
                    )
                }
            }
        }
        .firredCard(padding: 0)
    }
}

public struct AccountRowView: View {
    public let account: Account
    public let formattedBalance: String
    public let onEdit: () -> Void
    public let onDelete: () -> Void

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
        if let details = account.realEstateDetails {
            var parts = [details.propertyType.rawValue]
            let loc = details.location.trimmingCharacters(in: .whitespacesAndNewlines)
            if !loc.isEmpty { parts.append(loc) }
            if details.mortgageBalanceNative > 0 {
                parts.append(String(format: "%.0f%% loan", details.loanToValuePercent))
            }
            if let yield = details.grossRentalYieldPercent {
                parts.append(String(format: "%.1f%% rental yield", yield))
            }
            return parts.joined(separator: " · ")
        }
        var parts: [String] = []
        let institution = account.institution.trimmingCharacters(in: .whitespacesAndNewlines)
        if !institution.isEmpty { parts.append(institution) }
        parts.append(account.nativeCurrency.rawValue)
        if account.jurisdiction != .global { parts.append(account.jurisdiction.displayName) }
        return parts.joined(separator: " · ")
    }

    public var body: some View {
        HStack(spacing: FirredSpacing.m) {
            VStack(alignment: .leading, spacing: 1) {
                Text(account.name)
                    .font(.body.weight(.medium))
                Text(subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.leading, 64 - FirredSpacing.l)

            Spacer(minLength: FirredSpacing.m)

            AvailabilityChip(account.liquidityTier)

            Text(formattedBalance)
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .frame(minWidth: 110, alignment: .trailing)

            Menu {
                Button("Edit…", action: onEdit)
                Divider()
                Button("Delete…", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Actions for \(account.name)")
        }
        .padding(.horizontal, FirredSpacing.l)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onEdit)
        .contextMenu {
            Button("Edit…", action: onEdit)
            Button("Delete…", role: .destructive, action: onDelete)
        }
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
                .font(.title3.weight(.bold))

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
                    .foregroundStyle(AssetGroup.realEstate.tint)
                Text(existingAccount == nil ? "Add Real Estate Asset" : "Edit Real Estate Asset")
                    .font(.title3.weight(.bold))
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

/// Net worth, how quickly it can be used, and the share of each category.
private struct PortfolioSummaryCard: View {
    @Environment(AppStore.self) private var store
    let summaries: [AssetGroupSummary]

    var body: some View {
        let usable = store.balanceInBaseCurrency(forTier: .instant) + store.balanceInBaseCurrency(forTier: .standardT3)
        let slow = store.balanceInBaseCurrency(forTier: .penaltyOrConditional) + store.balanceInBaseCurrency(forTier: .locked)
        let total = summaries.reduce(Decimal.zero) { $0 + $1.totalBase }
        let home = store.profile.homeCountry

        VStack(alignment: .leading, spacing: FirredSpacing.l) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: FirredSpacing.l, alignment: .topLeading)],
                      alignment: .leading, spacing: FirredSpacing.l) {
                figure("Net worth", store.formatMoney(store.totalNetWorthInBaseCurrency),
                       "\(store.formatCompactMoney(store.domesticAssetsBase)) in \(home.displayName) · \(store.formatCompactMoney(store.offshoreAssetsBase)) abroad")
                figure("Usable within a few days", store.formatMoney(usable), "Cash, funds and stocks",
                       help: "Money you could have in your bank account within about three working days.")
                figure("Locked or slow to sell", store.formatMoney(slow), "Retirement, fixed deposits, property and similar")
            }

            if total > 0 {
                AllocationBar(summaries: summaries, total: total)
            }
        }
        .firredCard(padding: 20)
    }

    private func figure(_ title: String, _ value: String, _ caption: String, help: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(title).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                if let help { InfoButton(help) }
            }
            Text(value).font(.title2.weight(.bold)).monospacedDigit()
            Text(caption).font(.footnote).foregroundStyle(.secondary)
        }
    }
}

/// Stacked bar of category shares with a legend.
private struct AllocationBar: View {
    let summaries: [AssetGroupSummary]
    let total: Decimal

    private func fraction(_ amount: Decimal) -> Double {
        total > 0 ? NSDecimalNumber(decimal: amount / total).doubleValue : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FirredSpacing.s) {
            GeometryReader { geo in
                let gaps = CGFloat(max(summaries.count - 1, 0)) * 2
                HStack(spacing: 2) {
                    ForEach(summaries) { summary in
                        Rectangle()
                            .fill(summary.group.tint)
                            .frame(width: max(0, (geo.size.width - gaps) * CGFloat(fraction(summary.totalBase))))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 10)
            .accessibilityHidden(true)

            FlowLegend(items: summaries.map { ($0.group, fraction($0.totalBase)) })
        }
        .accessibilityElement(children: .combine)
    }
}

private struct FlowLegend: View {
    let items: [(AssetGroup, Double)]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: FirredSpacing.m, alignment: .leading)],
                  alignment: .leading, spacing: 6) {
            ForEach(items, id: \.0) { group, share in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2).fill(group.tint).frame(width: 10, height: 10)
                    Text(group.displayName).foregroundStyle(.secondary)
                    Text(share.formatted(.percent.precision(.fractionLength(1))))
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }
                .font(.footnote)
            }
        }
    }
}
