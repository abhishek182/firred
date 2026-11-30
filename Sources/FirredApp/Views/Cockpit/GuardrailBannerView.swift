import SwiftUI
import FirredCore

public struct GuardrailBannerView: View {
    public let status: GuardrailStatus
    public let currentRate: Double

    public init(status: GuardrailStatus, currentRate: Double = 3.14) {
        self.status = status
        self.currentRate = currentRate
    }

    private var statusColor: Color {
        switch status {
        case .safeCorridor, .prosperityAllowed:
            return Color(hex: "10b981")
        case .caution:
            return Color(hex: "f59e0b")
        case .capitalPreservationTriggered:
            return Color(hex: "f43f5e")
        }
    }

    private var statusTitle: String {
        switch status {
        case .safeCorridor:
            return "SAFE ZONE (CORRIDOR)"
        case .prosperityAllowed:
            return "PROSPERITY EXPANSION ZONE"
        case .caution:
            return "CAUTION CORRIDOR"
        case .capitalPreservationTriggered:
            return "CAPITAL PRESERVATION TRIGGERED"
        }
    }

    public var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: status == .capitalPreservationTriggered ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(statusColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(statusTitle)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(statusColor)

                    Text("•")
                        .foregroundStyle(.secondary)

                    Text("CWR: \(String(format: "%.2f%%", currentRate))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(.primary)
                }

                Text(status.recommendation)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(statusColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(statusColor.opacity(0.3), lineWidth: 1)
        )
    }
}
