import SwiftUI
import FirredCore

public struct GemmaCopilotDrawerView: View {
    @Environment(AppStore.self) private var store
    @State private var queryText: String = ""

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 28)
                    Image(systemName: "sparkles")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Gemma 2 Copilot")
                        .font(.system(size: 13, weight: .bold))
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color(hex: "10b981"))
                            .frame(width: 6, height: 6)
                        Text("Local Apple Silicon (Air-Gapped)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color(hex: "10b981"))
                    }
                }

                Spacer()

                Text("2B IT")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(6)
            }
            .padding(16)
            .border(width: 1, edges: [.bottom], color: Color.secondary.opacity(0.15))

            // Body Insights
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    PreviewNotice("Sample insights. The copilot isn't connected to your data yet, so these suggestions are placeholders.")

                    // Decumulation Strategy Card
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(Color(hex: "6366f1"))
                            Text("Optimal Q4 Decumulation Plan")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(hex: "818cf8"))
                        }

                        Text("Your Current Withdrawal Rate is **\(store.formatPercent(store.currentWithdrawalRate))**, comfortably within the safe corridor below the 3.90% preservation threshold.\n\n**Recommendation:** Pull **\(store.formatCompactMoney(250_000, in: .inr))** from Indian High-Yield Cash reserve for upcoming expenses. US equities are elevated; allow them to compound without foreign repatriation drag.")
                            .font(.system(size: 11))
                            .foregroundStyle(.primary.opacity(0.85))
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color(hex: "6366f1").opacity(0.08))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(hex: "6366f1").opacity(0.25), lineWidth: 1)
                    )

                    // SRR Defense Card
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sequence Risk Defense")
                            .font(.system(size: 12, weight: .bold))
                        Text("Your **\(String(format: "%.1f", store.cashRunwayMonths))-month** cash cushion insulates you from forced equity selling during a market correction. 55-year survival probability is **97.8%** across 10,000 historical Monte Carlo simulations.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.06))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                    )

                    // Tax Awareness Note
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cross-Border Tax Shield")
                            .font(.system(size: 12, weight: .bold))
                        Text("US dividend withholding applies at 25% under US-India DTAA. Indian LTCG grandfathering and ₹1.25L annual exempt threshold prioritized for next rebalancing.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.06))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                    )
                }
                .padding(16)
            }

            // Input Field Box
            VStack(spacing: 8) {
                HStack {
                    TextField("Ask Gemma about decumulation...", text: $queryText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                    Button(action: { queryText = "" }) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Color(hex: "6366f1"))
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(Color.secondary.opacity(0.08))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                )

                Text("Zero cloud telemetry • 100% on-device ANE/GPU")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .border(width: 1, edges: [.top], color: Color.secondary.opacity(0.15))
        }
        .frame(minWidth: 280, idealWidth: 320, maxWidth: 360)
        .background(.background)
    }
}

private extension View {
    func border(width: CGFloat, edges: [Edge], color: Color) -> some View {
        overlay(
            EdgeBorder(width: width, edges: edges).foregroundColor(color)
        )
    }
}

private struct EdgeBorder: Shape {
    var width: CGFloat
    var edges: [Edge]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for edge in edges {
            var x: CGFloat {
                switch edge {
                case .top, .bottom, .leading: return rect.minX
                case .trailing: return rect.maxX - width
                }
            }
            var y: CGFloat {
                switch edge {
                case .top, .leading, .trailing: return rect.minY
                case .bottom: return rect.maxY - width
                }
            }
            var w: CGFloat {
                switch edge {
                case .top, .bottom: return rect.width
                case .leading, .trailing: return width
                }
            }
            var h: CGFloat {
                switch edge {
                case .top, .bottom: return width
                case .leading, .trailing: return rect.height
                }
            }
            path.addRect(CGRect(x: x, y: y, width: w, height: h))
        }
        return path
    }
}
