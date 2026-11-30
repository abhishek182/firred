import SwiftUI
import FirredCore

public struct GuardrailsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    private var profile: UserProfile {
        store.profile
    }

    private func updateProfile(_ mutate: (inout UserProfile) -> Void) {
        var updated = store.profile
        mutate(&updated)
        store.updateProfile(updated)
    }

    private var capitalPreservationState: RuleStatusBadge {
        guard profile.isCapitalPreservationEnabled else {
            return RuleStatusBadge(label: "Disabled", color: .secondary)
        }
        switch store.guardrailStatus {
        case .capitalPreservationTriggered:
            return RuleStatusBadge(label: "Triggered (Active)", color: ThemeTokens.roseAccent)
        case .caution:
            return RuleStatusBadge(label: "Approaching (Caution)", color: ThemeTokens.amberAccent)
        case .safeCorridor, .prosperityAllowed:
            return RuleStatusBadge(label: "Inactive (Safe)", color: ThemeTokens.emeraldAccent)
        }
    }

    private var prosperityState: RuleStatusBadge {
        guard profile.isProsperityRuleEnabled else {
            return RuleStatusBadge(label: "Disabled", color: .secondary)
        }
        if store.guardrailStatus == .prosperityAllowed {
            return RuleStatusBadge(label: "Triggered (Active)", color: ThemeTokens.emeraldAccent)
        }
        return RuleStatusBadge(label: "Inactive (Standby)", color: ThemeTokens.emeraldAccent)
    }

    private var inflationSkipState: RuleStatusBadge {
        guard profile.isInflationSkipEnabled else {
            return RuleStatusBadge(label: "Disabled", color: .secondary)
        }
        if profile.isPriorYearReturnNegative {
            return RuleStatusBadge(label: "Triggered (Active)", color: ThemeTokens.amberAccent)
        }
        return RuleStatusBadge(label: "Inactive (Safe)", color: ThemeTokens.emeraldAccent)
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Spending Guardrails Diagnostics")
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Guyton-Klinger rules engine for long-horizon decumulation safety")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }

                    Spacer()

                    Button(action: {
                        updateProfile { p in
                            p.targetSWRPercent = 3.25
                            p.upperGuardrailPercent = 3.90
                            p.lowerGuardrailPercent = 2.60
                            p.isCapitalPreservationEnabled = true
                            p.capitalPreservationCutPercent = 10.0
                            p.isProsperityRuleEnabled = true
                            p.prosperityRaisePercent = 10.0
                            p.isInflationSkipEnabled = true
                            p.isPriorYearReturnNegative = false
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Reset Defaults")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    .tactile3DCard()
                }

                GuardrailBannerView(status: store.guardrailStatus, currentRate: store.currentWithdrawalRate)

                // TARGET SWR BAR
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("TARGET SAFE WITHDRAWAL RATE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.textSecondary)
                        Text("Current SWR: \(store.formatPercent(store.currentWithdrawalRate)) • Baseline Target: \(store.formatPercent(profile.targetSWRPercent))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                    }

                    Spacer()

                    Stepper(
                        value: Binding(
                            get: { profile.targetSWRPercent },
                            set: { newValue in
                                updateProfile { p in
                                    p.targetSWRPercent = (newValue * 100).rounded() / 100
                                    p.upperGuardrailPercent = min(8.0, max(p.upperGuardrailPercent, p.targetSWRPercent + 0.10))
                                    p.lowerGuardrailPercent = max(1.0, min(p.lowerGuardrailPercent, p.targetSWRPercent - 0.10))
                                }
                            }
                        ),
                        in: 2.0...5.0,
                        step: 0.05
                    ) {
                        Text(store.formatPercent(profile.targetSWRPercent))
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundStyle(ThemeTokens.amberAccent)
                    }

                    Button("Apply ±20%") {
                        updateProfile { p in
                            p.upperGuardrailPercent = ((p.targetSWRPercent * 1.20) * 100).rounded() / 100
                            p.lowerGuardrailPercent = ((p.targetSWRPercent * 0.80) * 100).rounded() / 100
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(ThemeTokens.amberAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .insetPanel()
                }
                .padding(16)
                .tactile3DCard()

                VStack(spacing: 16) {
                    // 1. CAPITAL PRESERVATION RULE
                    RuleCardView(
                        title: "1. Capital Preservation Rule (Cut Spending)",
                        condition: "Triggers if current SWR ≥ \(store.formatPercent(profile.upperGuardrailPercent))",
                        detail: "Cuts annual discretionary spending by \(Int(profile.capitalPreservationCutPercent.rounded()))% to prevent portfolio depletion during prolonged bear markets.",
                        badge: capitalPreservationState,
                        isEnabled: Binding(
                            get: { profile.isCapitalPreservationEnabled },
                            set: { enabled in updateProfile { $0.isCapitalPreservationEnabled = enabled } }
                        )
                    ) {
                        HStack(spacing: 20) {
                            RuleThresholdStepper(
                                label: "Upper Trigger SWR",
                                valueText: store.formatPercent(profile.upperGuardrailPercent),
                                value: Binding(
                                    get: { profile.upperGuardrailPercent },
                                    set: { val in updateProfile { $0.upperGuardrailPercent = (val * 100).rounded() / 100 } }
                                ),
                                range: (profile.targetSWRPercent + 0.10)...8.0,
                                step: 0.05
                            )

                            RuleThresholdStepper(
                                label: "Spending Cut",
                                valueText: "\(Int(profile.capitalPreservationCutPercent.rounded()))%",
                                value: Binding(
                                    get: { profile.capitalPreservationCutPercent },
                                    set: { val in updateProfile { $0.capitalPreservationCutPercent = val.rounded() } }
                                ),
                                range: 5...30,
                                step: 1
                            )
                        }
                    }

                    // 2. PROSPERITY RULE
                    RuleCardView(
                        title: "2. Prosperity Rule (Increase Spending)",
                        condition: "Triggers if current SWR ≤ \(store.formatPercent(profile.lowerGuardrailPercent))",
                        detail: "Increases spending by \(Int(profile.prosperityRaisePercent.rounded()))% to avoid excessive capital under-utilization during strong bull runs.",
                        badge: prosperityState,
                        isEnabled: Binding(
                            get: { profile.isProsperityRuleEnabled },
                            set: { enabled in updateProfile { $0.isProsperityRuleEnabled = enabled } }
                        )
                    ) {
                        HStack(spacing: 20) {
                            RuleThresholdStepper(
                                label: "Lower Trigger SWR",
                                valueText: store.formatPercent(profile.lowerGuardrailPercent),
                                value: Binding(
                                    get: { profile.lowerGuardrailPercent },
                                    set: { val in updateProfile { $0.lowerGuardrailPercent = (val * 100).rounded() / 100 } }
                                ),
                                range: 1.0...max(1.10, profile.targetSWRPercent - 0.10),
                                step: 0.05
                            )

                            RuleThresholdStepper(
                                label: "Spending Increase",
                                valueText: "\(Int(profile.prosperityRaisePercent.rounded()))%",
                                value: Binding(
                                    get: { profile.prosperityRaisePercent },
                                    set: { val in updateProfile { $0.prosperityRaisePercent = val.rounded() } }
                                ),
                                range: 5...30,
                                step: 1
                            )
                        }
                    }

                    // 3. INFLATION SKIP RULE
                    RuleCardView(
                        title: "3. Inflation Skip Rule",
                        condition: "Triggers after a negative portfolio return year (skips \(store.formatPercent(profile.homeCountryInflationPercent, decimals: 1)) raise)",
                        detail: "Freezes the annual inflation raise to protect capital after market drawdowns.",
                        badge: inflationSkipState,
                        isEnabled: Binding(
                            get: { profile.isInflationSkipEnabled },
                            set: { enabled in updateProfile { $0.isInflationSkipEnabled = enabled } }
                        )
                    ) {
                        HStack(spacing: 20) {
                            Toggle(isOn: Binding(
                                get: { profile.isPriorYearReturnNegative },
                                set: { val in updateProfile { $0.isPriorYearReturnNegative = val } }
                            )) {
                                Text("Prior year portfolio return was negative")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(theme.textPrimary)
                            }
                            .toggleStyle(.switch)
                            .controlSize(.small)

                            Spacer()

                            RuleThresholdStepper(
                                label: "Inflation Baseline",
                                valueText: store.formatPercent(profile.homeCountryInflationPercent, decimals: 1),
                                value: Binding(
                                    get: { profile.homeCountryInflationPercent },
                                    set: { val in updateProfile { $0.homeCountryInflationPercent = (val * 10).rounded() / 10 } }
                                ),
                                range: 1.0...15.0,
                                step: 0.5
                            )
                        }
                    }
                }
            }
            .padding(28)
        }
    }
}

public struct RuleStatusBadge: Sendable {
    public let label: String
    public let color: Color

    public init(label: String, color: Color) {
        self.label = label
        self.color = color
    }
}

public struct RuleCardView<Controls: View>: View {
    public let title: String
    public let condition: String
    public let detail: String
    public let badge: RuleStatusBadge
    @Binding public var isEnabled: Bool
    private let controls: Controls
    @Environment(\.colorScheme) var colorScheme

    public init(
        title: String,
        condition: String,
        detail: String,
        badge: RuleStatusBadge,
        isEnabled: Binding<Bool>,
        @ViewBuilder controls: () -> Controls
    ) {
        self.title = title
        self.condition = condition
        self.detail = detail
        self.badge = badge
        self._isEnabled = isEnabled
        self.controls = controls()
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(theme.textPrimary)

                Spacer()

                Text(badge.label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(badge.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .insetPanel()

                Toggle("", isOn: $isEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            Text(condition)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(isEnabled ? ThemeTokens.amberAccent : theme.textSecondary)

            Text(detail)
                .font(.system(size: 12))
                .foregroundStyle(theme.textSecondary)

            controls
                .disabled(!isEnabled)
                .opacity(isEnabled ? 1.0 : 0.45)
                .padding(12)
                .insetPanel()
        }
        .padding(18)
        .tactile3DCard()
    }
}

private struct RuleThresholdStepper: View {
    let label: String
    let valueText: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            Stepper(value: $value, in: range, step: step) {
                Text(valueText)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.textPrimary)
                    .frame(minWidth: 48, alignment: .trailing)
            }
        }
    }
}
