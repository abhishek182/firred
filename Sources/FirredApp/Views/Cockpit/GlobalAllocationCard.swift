import SwiftUI
import FirredCore

public struct GlobalAllocationCard: View {
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("GLOBAL ASSET ALLOCATION (US VS. INDIA)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Rebalanced Q3")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: "6366f1"))
            }

            // Allocation Rows
            VStack(spacing: 12) {
                ForEach(store.assetAllocations) { slice in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(slice.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.primary.opacity(0.85))
                                .lineLimit(1)
                            Spacer()
                            Text("\(String(format: "%.1f%%", slice.percentage)) • \(store.formatCompactMoney(slice.amountBase))")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }

                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.secondary.opacity(0.12))
                                    .frame(height: 6)

                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(hex: slice.colorHex))
                                    .frame(width: geo.size.width * CGFloat(slice.percentage / 100), height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
        .padding(18)
        .tactile3DCard()
    }
}
