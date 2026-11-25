import SwiftUI
import FirredCore

public struct RecentWithdrawalLedgerCard: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df
    }()

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("RECENT WITHDRAWAL LEDGER")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: {
                    store.selectedTab = "withdrawals"
                }) {
                    Text("View Full Ledger →")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color(hex: "6366f1"))
                }
                .buttonStyle(.plain)
            }

            // Entries List
            if store.withdrawals.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    Text("No withdrawals logged yet. Use Withdrawal Ledger to add entries.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(12)
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(10)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.withdrawals.prefix(3)) { record in
                    HStack(spacing: 12) {
                        // Badge
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(record.currency == .usd ? Color.blue.opacity(0.12) : Color(hex: "10b981").opacity(0.12))
                                .frame(width: 34, height: 34)

                            if record.currency == .usd {
                                Text("🇺🇸")
                                    .font(.system(size: 14))
                            } else {
                                Text("T+0")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: "10b981"))
                            }
                        }

                        // Info
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.sourceAccountName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text("\(dateFormatter.string(from: record.date)) • \(record.category)")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        // Amount & Tax Tag
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("-\(store.formatMoney(record.amountNative, in: record.currency))")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(hex: "f43f5e"))

                            Text(record.notes.isEmpty ? "Tax-Optimal Cash" : record.notes)
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(10)
                    .background(Color.secondary.opacity(0.05))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                    )
                }
            }
        }
        }
        .padding(18)
        .tactile3DCard()
    }
}
