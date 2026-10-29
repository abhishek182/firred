import SwiftUI
import FirredCore

public struct SWRCapacityCard: View {
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("ANNUALIZED WITHDRAWAL RATE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Safe Corridor")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: "10b981").opacity(0.15))
                    .foregroundStyle(Color(hex: "10b981"))
                    .cornerRadius(12)
            }

            // Metric & Cap
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(store.formatPercent(store.currentWithdrawalRate))
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: "10b981"))

                        Text("/ \(store.formatPercent(store.profile.targetSWRPercent)) Target")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Safe Annual Cap")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text("\(store.formatCompactMoney(store.safeSpendingLimitBase))/yr")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                }
            }

            // Corridor Visualizer Bar
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        // Background track
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 8)

                        // Three color segments (Prosperity / Safe / Danger)
                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "10b981"))
                                .frame(width: geo.size.width * 0.75)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "f59e0b"))
                                .frame(width: geo.size.width * 0.15)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "f43f5e"))
                                .frame(width: max(0, geo.size.width * 0.10 - 4))
                        }
                        .frame(height: 8)
                    }
                }
                .frame(height: 8)

                // Range Labels
                HStack {
                    Text(String(format: "%.2f%% Lower", store.profile.lowerGuardrailPercent))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("▲ \(store.formatPercent(store.currentWithdrawalRate))")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: "10b981"))
                    Spacer()
                    Text(String(format: "%.2f%% Upper", store.profile.upperGuardrailPercent))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(18)
        .tactile3DCard()
    }
}
