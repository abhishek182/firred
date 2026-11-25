import SwiftUI
import FirredCore

/// A single row in the review table showing a holding that needs user classification.
public struct ReviewItemView: View {
    @Binding public var item: ReviewHoldingItem
    @Environment(\.colorScheme) var colorScheme

    public init(item: Binding<ReviewHoldingItem>) {
        self._item = item
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 12) {
            // Confidence Indicator
            ZStack {
                Circle()
                    .fill(confidenceColor.opacity(0.15))
                    .frame(width: 32, height: 32)
                Text(String(format: "%.0f", item.confidence * 100))
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(confidenceColor)
            }

            // Instrument Info
            VStack(alignment: .leading, spacing: 2) {
                Text(item.symbol)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)

                Text(item.name)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)

                Text(item.sourceFileName)
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textSecondary.opacity(0.7))
            }
            .frame(minWidth: 140, alignment: .leading)

            Spacer()

            // Value
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(item.currency.symbol) \(NSDecimalNumber(decimal: item.value).intValue.formatted())")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.textPrimary)

                Text("Qty: \(NSDecimalNumber(decimal: item.quantity).stringValue)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(width: 100, alignment: .trailing)

            // Category Picker
            Picker("", selection: $item.selectedCategory) {
                ForEach(InstrumentCategory.allCases) { cat in
                    Text(cat.displayName).tag(cat)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 160)
            .font(.system(size: 11))
        }
        .padding(10)
        .insetPanel()
    }

    private var confidenceColor: Color {
        if item.confidence >= 0.70 { return Color.emerald }
        if item.confidence >= 0.50 { return Color.amber }
        return Color(hex: "ef4444")
    }
}
