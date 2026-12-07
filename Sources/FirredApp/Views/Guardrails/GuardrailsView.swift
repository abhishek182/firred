import SwiftUI
import FirredCore

/// Guardrails: current status against the safe range, the plan (target and bands), and the three
/// Guyton-Klinger rules in plain language. Technical rule names appear only as small print.
public struct GuardrailsView: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private var profile: UserProfile { store.profile }

    private func updateProfile(_ mutate: (inout UserProfile) -> Void) {
        var updated = store.profile
        mutate(&updated)
        store.updateProfile(updated)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FirredSpacing.l) {
                statusCard

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: FirredSpacing.l) {
                        planCard.frame(minWidth: 340)
                        rulesCard.frame(minWidth: 420)
                    }
                    VStack(alignment: .leading, spacing: FirredSpacing.l) {
                        planCard
                        rulesCard
                    }
                }

                Label("Based on the Guyton-Klinger guardrails method for long retirements.", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .firredPage()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    resetDefaults()
                } label: {
                    Label("Reset to Defaults", systemImage: "arrow.counterclockwise")
                }
                .help("Reset target, guardrails and rules to the defaults")
            }
        }
    }

    // MARK: - Status

    private var statusCard: some View {
        let status = store.guardrailStatus
        return VStack(alignment: .leading, spacing: FirredSpacing.m) {
            StatusBadge(status.plainLabel, systemImage: status.symbol, tone: status.tone)

            let rate = Text(store.formatPercent(store.currentWithdrawalRate, decimals: 1)).bold()
            let range = Text("\(store.formatPercent(profile.lowerGuardrailPercent, decimals: 1)) – \(store.formatPercent(profile.upperGuardrailPercent, decimals: 1))").bold()
            Text("Your withdrawal rate is \(rate). Guardrails only change your budget if it moves outside \(range).")
                .font(.title3)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)

            GuardrailCorridorBar(
                currentRate: store.currentWithdrawalRate,
                lower: profile.lowerGuardrailPercent,
                upper: profile.upperGuardrailPercent,
                formatPercent: { store.formatPercent($0, decimals: 1) }
            )
            .padding(.top, FirredSpacing.s)
        }
        .firredCard(padding: 24)
    }

    // MARK: - Plan

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your plan").font(.headline).padding(.bottom, FirredSpacing.s)

            settingRow("Target withdrawal rate", hint: "What you aim to take out each year") {
                Stepper(value: Binding(
                    get: { profile.targetSWRPercent },
                    set: { newValue in
                        updateProfile { p in
                            p.targetSWRPercent = (newValue * 100).rounded() / 100
                            p.upperGuardrailPercent = min(8.0, max(p.upperGuardrailPercent, p.targetSWRPercent + 0.10))
                            p.lowerGuardrailPercent = max(1.0, min(p.lowerGuardrailPercent, p.targetSWRPercent - 0.10))
                        }
                    }
                ), in: 2.0...5.0, step: 0.05) {
                    valueText(store.formatPercent(profile.targetSWRPercent))
                }
            }

            settingRow("Cut back above", hint: "Upper guardrail") {
                Stepper(value: Binding(
                    get: { profile.upperGuardrailPercent },
                    set: { val in updateProfile { $0.upperGuardrailPercent = (val * 100).rounded() / 100 } }
                ), in: (profile.targetSWRPercent + 0.10)...8.0, step: 0.05) {
                    valueText(store.formatPercent(profile.upperGuardrailPercent))
                }
            }

            settingRow("Spend more below", hint: "Lower guardrail") {
                Stepper(value: Binding(
                    get: { profile.lowerGuardrailPercent },
                    set: { val in updateProfile { $0.lowerGuardrailPercent = (val * 100).rounded() / 100 } }
                ), in: 1.0...max(1.10, profile.targetSWRPercent - 0.10), step: 0.05) {
                    valueText(store.formatPercent(profile.lowerGuardrailPercent))
                }
            }

            HStack {
                Spacer()
                Button("Set guardrails to ±20% of target") {
                    updateProfile { p in
                        p.upperGuardrailPercent = ((p.targetSWRPercent * 1.20) * 100).rounded() / 100
                        p.lowerGuardrailPercent = ((p.targetSWRPercent * 0.80) * 100).rounded() / 100
                    }
                }
                .buttonStyle(.link)
                .font(.callout)
            }
            .padding(.top, FirredSpacing.s)
        }
        .firredCard()
    }

    // MARK: - Rules

    private var rulesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Rules").font(.headline)
            Text("Applied once a year when you review your budget.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, FirredSpacing.s)

            RuleRow(
                title: "Cut back when spending runs high",
                detail: "If your rate goes above \(store.formatPercent(profile.upperGuardrailPercent, decimals: 1)), lower next year's budget by \(Int(profile.capitalPreservationCutPercent.rounded()))%.",
                technicalName: "Capital preservation rule",
                state: capitalPreservationState,
                isEnabled: Binding(
                    get: { profile.isCapitalPreservationEnabled },
                    set: { enabled in updateProfile { $0.isCapitalPreservationEnabled = enabled } }
                )
            ) {
                Stepper(value: Binding(
                    get: { profile.capitalPreservationCutPercent },
                    set: { val in updateProfile { $0.capitalPreservationCutPercent = val.rounded() } }
                ), in: 5...30, step: 1) {
                    Text("Cut by \(Int(profile.capitalPreservationCutPercent.rounded()))%").monospacedDigit()
                }
            }

            Divider()

            RuleRow(
                title: "Spend more after strong years",
                detail: "If your rate drops below \(store.formatPercent(profile.lowerGuardrailPercent, decimals: 1)), raise next year's budget by \(Int(profile.prosperityRaisePercent.rounded()))%.",
                technicalName: "Prosperity rule",
                state: prosperityState,
                isEnabled: Binding(
                    get: { profile.isProsperityRuleEnabled },
                    set: { enabled in updateProfile { $0.isProsperityRuleEnabled = enabled } }
                )
            ) {
                Stepper(value: Binding(
                    get: { profile.prosperityRaisePercent },
                    set: { val in updateProfile { $0.prosperityRaisePercent = val.rounded() } }
                ), in: 5...30, step: 1) {
                    Text("Raise by \(Int(profile.prosperityRaisePercent.rounded()))%").monospacedDigit()
                }
            }

            Divider()

            RuleRow(
                title: "Skip the inflation raise after a losing year",
                detail: "If your portfolio lost money last year, keep the budget flat instead of adding \(store.formatPercent(profile.homeCountryInflationPercent, decimals: 1)) inflation.",
                technicalName: "Inflation rule",
                state: inflationSkipState,
                isEnabled: Binding(
                    get: { profile.isInflationSkipEnabled },
                    set: { enabled in updateProfile { $0.isInflationSkipEnabled = enabled } }
                )
            ) {
                VStack(alignment: .leading, spacing: FirredSpacing.s) {
                    Toggle("My portfolio lost money last year", isOn: Binding(
                        get: { profile.isPriorYearReturnNegative },
                        set: { val in updateProfile { $0.isPriorYearReturnNegative = val } }
                    ))
                    .toggleStyle(.checkbox)

                    Stepper(value: Binding(
                        get: { profile.homeCountryInflationPercent },
                        set: { val in updateProfile { $0.homeCountryInflationPercent = (val * 10).rounded() / 10 } }
                    ), in: 1.0...15.0, step: 0.5) {
                        Text("Inflation \(store.formatPercent(profile.homeCountryInflationPercent, decimals: 1))").monospacedDigit()
                    }
                }
            }
        }
        .firredCard()
    }

    // MARK: - Rule states

    private var capitalPreservationState: RuleState {
        guard profile.isCapitalPreservationEnabled else { return .off }
        switch store.guardrailStatus {
        case .capitalPreservationTriggered: return RuleState(label: "Active now", tone: .negative)
        case .caution: return RuleState(label: "Getting close", tone: .caution)
        case .safeCorridor, .prosperityAllowed: return RuleState(label: "Not needed", tone: .positive)
        }
    }

    private var prosperityState: RuleState {
        guard profile.isProsperityRuleEnabled else { return .off }
        if store.guardrailStatus == .prosperityAllowed { return RuleState(label: "Active now", tone: .positive) }
        return RuleState(label: "Not needed", tone: .neutral)
    }

    private var inflationSkipState: RuleState {
        guard profile.isInflationSkipEnabled else { return .off }
        if profile.isPriorYearReturnNegative { return RuleState(label: "Active now", tone: .caution) }
        return RuleState(label: "Not needed", tone: .positive)
    }

    // MARK: - Helpers

    private func resetDefaults() {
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
    }

    private func valueText(_ text: String) -> some View {
        Text(text)
            .font(.body.weight(.semibold))
            .monospacedDigit()
            .frame(minWidth: 56, alignment: .trailing)
    }

    private func settingRow<Control: View>(_ title: String, hint: String, @ViewBuilder control: () -> Control) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: FirredSpacing.l) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                    Text(hint).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: FirredSpacing.m)
                control()
            }
            .padding(.vertical, 10)
        }
    }
}

/// Status of one guardrail rule, shown as a badge.
struct RuleState {
    let label: String
    let tone: StatusTone

    static let off = RuleState(label: "Off", tone: .neutral)
}

/// One rule: plain title and sentence, small technical name, state badge, on/off switch, and its settings.
private struct RuleRow<Controls: View>: View {
    let title: String
    let detail: String
    let technicalName: String
    let state: RuleState
    @Binding var isEnabled: Bool
    let controls: Controls

    init(
        title: String,
        detail: String,
        technicalName: String,
        state: RuleState,
        isEnabled: Binding<Bool>,
        @ViewBuilder controls: () -> Controls
    ) {
        self.title = title
        self.detail = detail
        self.technicalName = technicalName
        self.state = state
        self._isEnabled = isEnabled
        self.controls = controls()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FirredSpacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: FirredSpacing.m) {
                Text(title).font(.body.weight(.semibold))
                Spacer(minLength: FirredSpacing.s)
                StatusBadge(state.label, tone: state.tone)
                Toggle(title, isOn: $isEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
            Text(detail)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if isEnabled {
                controls
                    .padding(.top, 2)
            }
            Text(technicalName)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, FirredSpacing.m)
    }
}
