import SwiftUI
import FirredCore

public struct AnnualSpendingCard: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private var currentMonth: Int {
        Calendar.current.component(.month, from: Date())
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("YEAR-TO-DATE BURN RATE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Month \(currentMonth) of 12")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            // Big Metric & Remaining Cushion
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(store.formatCompactMoney(store.ytdBurnBase))
                        .font(.system(size: 32, weight: .black, design: .rounded))

                    Text("withdrawn")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Remaining Cushion")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(store.formatCompactMoney(store.remainingSafeCushionBase))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: "10b981"))
                }
            }

            // Pacing Status Row
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Color(hex: "10b981"))
                Text("Pacing 4.2% below annual maximum safe cap.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)
        }
        .padding(18)
        .tactile3DCard()
    }
}
