import SwiftUI
import FirredCore

public struct CashCushionCard: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private var runwayPercent: Double {
        min(1.0, store.cashRunwayMonths / Double(store.profile.cashCushionTargetMonths))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("CASH CUSHION RUNWAY")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Target: \(store.profile.cashCushionTargetMonths) Mos")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: "10b981").opacity(0.15))
                    .foregroundStyle(Color(hex: "10b981"))
                    .cornerRadius(12)
            }

            // Big Metric & Cash Reserve
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%.1f", store.cashRunwayMonths))
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: "10b981"))

                    Text("Months")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Bucket 1 Liquid Cash")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(store.formatCompactMoney(store.bucket1CashBase))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                }
            }

            // Battery Style Progress Bar
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 8)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "10b981"), Color(hex: "14b8a6")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * CGFloat(runwayPercent), height: 8)
                    }
                }
                .frame(height: 8)

                // Subtitle Note
                HStack {
                    Text("\(Int(runwayPercent * 100))% of 3-Year Bear Market Buffer")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Zero forced selling")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color(hex: "10b981"))
                }
            }
        }
        .padding(18)
        .tactile3DCard()
    }
}
