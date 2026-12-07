import SwiftUI

public struct SidebarView: View {
    @Binding public var selectedTab: String
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init(selectedTab: Binding<String>) {
        self._selectedTab = selectedTab
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        let profile = store.profile
        let trimmedName = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = trimmedName.isEmpty ? "Your Profile" : trimmedName
        let initials = String(
            trimmedName.split(separator: " ").prefix(2).compactMap { $0.first }
        ).uppercased()
        let horizonYears = max(0, profile.lifeExpectancyAge - profile.currentAge)

        VStack(alignment: .leading, spacing: 20) {
            // PROFILE CARD
            HStack(spacing: 12) {
                Text(initials.isEmpty ? "?" : initials)
                    .font(.system(size: 11, weight: .black))
                    .frame(width: 36, height: 36)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "fde68a"), Color(hex: "d97706")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .foregroundStyle(.black)
                    .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.textPrimary)
                    Text("Age \(profile.currentAge) • \(horizonYears)y horizon")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
            }
            .padding(12)
            .tactile3DCard()

            Text("DECUMULATION CORE")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 6)

            // NAV ITEMS
            VStack(spacing: 6) {
                SidebarNavItem(id: "cockpit", title: "Cockpit", icon: "square.grid.2x2.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "accounts", title: "Accounts & Assets", icon: "wallet.pass.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "withdrawals", title: "Withdrawal Ledger", icon: "arrow.up.right.circle.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "guardrails", title: "Guardrails", icon: "checkmark.shield.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "simulations", title: "Monte Carlo Tests", icon: "chart.line.uptrend.xyaxis", selectedTab: $selectedTab)
                SidebarNavItem(id: "settings", title: "Settings & Theme", icon: "gearshape.fill", selectedTab: $selectedTab)
            }

            Spacer()

            // VAULT BADGE
            HStack(spacing: 10) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.textSecondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("On-Device Vault")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                    Text("Air-gapped calculation engine")
                        .font(.system(size: 9))
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .padding(10)
            .insetPanel()
        }
        .padding(.top, 44)
        .padding([.horizontal, .bottom], 14)
        .frame(width: 240)
        .background(colorScheme == .dark ? Color(hex: "12141b") : Color(hex: "f1f5f9"))
    }
}

public struct SidebarNavItem: View {
    public let id: String
    public let title: String
    public let icon: String
    @Binding public var selectedTab: String
    @Environment(\.colorScheme) var colorScheme

    public init(id: String, title: String, icon: String, selectedTab: Binding<String>) {
        self.id = id
        self.title = title
        self.icon = icon
        self._selectedTab = selectedTab
    }

    public var isSelected: Bool { selectedTab == id }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        Button(action: { selectedTab = id }) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(GroupModifier(isActive: isSelected))
    }
}

public struct GroupModifier: ViewModifier {
    public let isActive: Bool

    public init(isActive: Bool) {
        self.isActive = isActive
    }

    @ViewBuilder
    public func body(content: Content) -> some View {
        if isActive {
            content.tactile3DSelection()
        } else {
            content
        }
    }
}
