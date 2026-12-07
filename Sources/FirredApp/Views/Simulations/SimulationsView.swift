import SwiftUI
import FirredCore

public struct SimulationsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Monte Carlo Stress Tests")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.primary)
                    Text("10,000 sequence-of-returns simulations with historical crisis replays")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }

                PreviewNotice("Preview only. The simulation engine isn't built yet, so the figures below are illustrative and not based on your portfolio.")

                VStack(alignment: .leading, spacing: 14) {
                    Text("PERCENTILE OUTCOMES OVER 55 YEARS")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.secondary)
                    
                    HStack(spacing: 16) {
                        PercentileCard(label: "90th Percentile (Bull)", value: "₹48.2 Cr", color: Color.green)
                        PercentileCard(label: "50th Percentile (Median)", value: "₹18.5 Cr", color: Color.accentColor)
                        PercentileCard(label: "10th Percentile (Bear)", value: "₹6.1 Cr", color: Color.red)
                    }
                }
                .padding(20)
                .firredCard(padding: 0)

                // Historical Crisis Stress-Test Replays
                VStack(alignment: .leading, spacing: 14) {
                    Text("HISTORICAL CRISIS STRESS-TEST REPLAYS")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.secondary)

                    VStack(spacing: 10) {
                        CrisisReplayRow(crisis: "1929 Great Crash", drawdown: "-86% Equities", recovery: "4.2 Years via Bucket 1", survival: "100% (No forced liquidation)")
                        CrisisReplayRow(crisis: "1973 Stagflation Oil Shock", drawdown: "-48% Real / 12% Inflation", recovery: "3.5 Years", survival: "100% (Guardrail Skip Rule)")
                        CrisisReplayRow(crisis: "2000 Dot-Com Tech Crash", drawdown: "-49% S&P / -78% Nasdaq", recovery: "2.8 Years", survival: "100% (Multi-Asset Buffer)")
                        CrisisReplayRow(crisis: "2008 Great Financial Crisis", drawdown: "-56% Global Equities", recovery: "34 Mos Cushion", survival: "100% (Cash Buffer Shield)")
                    }
                }
                .padding(20)
                .firredCard(padding: 0)
            }
            .padding(28)
        }
    }
}

public struct PercentileCard: View {
    public let label: String
    public let value: String
    public let color: Color
    @Environment(\.colorScheme) var colorScheme

    public init(label: String, value: String, color: Color) {
        self.label = label
        self.value = value
        self.color = color
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 10, weight: .bold)).foregroundStyle(Color.secondary)
            Text(value).font(.system(size: 18, weight: .bold, design: .monospaced)).foregroundStyle(color)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
    }
}

public struct CrisisReplayRow: View {
    public let crisis: String
    public let drawdown: String
    public let recovery: String
    public let survival: String
    @Environment(\.colorScheme) var colorScheme

    public init(crisis: String, drawdown: String, recovery: String, survival: String) {
        self.crisis = crisis
        self.drawdown = drawdown
        self.recovery = recovery
        self.survival = survival
    }

    public var body: some View {

        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(crisis).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.primary)
                Text(drawdown).font(.system(size: 10, design: .monospaced)).foregroundStyle(Color.red)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(survival).font(.system(size: 11, weight: .semibold)).foregroundStyle(StatusTone.positive.color)
                Text("Buffer runway: \(recovery)").font(.system(size: 10)).foregroundStyle(Color.secondary)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
    }
}
