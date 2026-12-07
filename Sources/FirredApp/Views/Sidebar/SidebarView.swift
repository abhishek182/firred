import SwiftUI
import FirredCore

/// Screens reachable from the sidebar. Raw values match `AppStore.selectedTab`.
public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case overview = "cockpit"
    case accounts = "accounts"
    case spending = "withdrawals"
    case guardrails = "guardrails"
    case simulations = "simulations"

    public var id: String { rawValue }

    /// Sections shown in the sidebar. Simulations stays hidden until the Monte Carlo engine exists.
    public static let visible: [AppSection] = [.overview, .accounts, .spending, .guardrails]

    public var title: String {
        switch self {
        case .overview: return "Overview"
        case .accounts: return "Accounts"
        case .spending: return "Spending"
        case .guardrails: return "Guardrails"
        case .simulations: return "Projections"
        }
    }

    /// One plain sentence that says what the screen is for. Shown as the window subtitle.
    public var subtitle: String {
        switch self {
        case .overview: return "Are you spending at a safe rate?"
        case .accounts: return "Everything you own, grouped by type"
        case .spending: return "What you've taken out, and whether it fits your plan"
        case .guardrails: return "When to cut back, and when you can spend more"
        case .simulations: return "How your plan holds up in bad markets"
        }
    }

    public var systemImage: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.33percent"
        case .accounts: return "wallet.pass"
        case .spending: return "arrow.up.right.circle"
        case .guardrails: return "checkmark.shield"
        case .simulations: return "chart.line.uptrend.xyaxis"
        }
    }

    public init(tab: String) {
        self = AppSection(rawValue: tab) ?? .overview
    }
}

/// Native source-list sidebar: sections, then the profile and a privacy note pinned to the bottom.
public struct SidebarView: View {
    @Binding public var selection: AppSection?
    @Environment(AppStore.self) private var store

    public init(selection: Binding<AppSection?>) {
        self._selection = selection
    }

    public var body: some View {
        List(selection: $selection) {
            Section("Firred") {
                ForEach(AppSection.visible) { section in
                    Label(section.title, systemImage: section.systemImage)
                        .tag(section)
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer
        }
    }

    private var footer: some View {
        let profile = store.profile
        let trimmedName = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let initials = String(trimmedName.split(separator: " ").prefix(2).compactMap { $0.first }).uppercased()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(initials.isEmpty ? "?" : initials)
                    .font(.caption.weight(.bold))
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.accentColor.opacity(0.18)))
                VStack(alignment: .leading, spacing: 0) {
                    Text(trimmedName.isEmpty ? "Your profile" : trimmedName)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                    Text("Age \(profile.currentAge) · plan to \(profile.lifeExpectancyAge)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                SettingsLink {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help("Settings (⌘,)")
            }
            Label("Stored only on this Mac", systemImage: "lock")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
    }
}
