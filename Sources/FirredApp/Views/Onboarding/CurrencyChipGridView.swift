import SwiftUI
import FirredCore

/// Multi-select chip grid for selecting active investment holding currencies.
public struct CurrencyChipGridView: View {
    @Binding public var activeCurrencies: Set<CurrencyCode>
    public let baseCurrency: CurrencyCode
    @Environment(\.colorScheme) var colorScheme

    public init(activeCurrencies: Binding<Set<CurrencyCode>>, baseCurrency: CurrencyCode) {
        self._activeCurrencies = activeCurrencies
        self.baseCurrency = baseCurrency
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 8) {
            ForEach(CurrencyCode.allCases) { currency in
                let isSelected = activeCurrencies.contains(currency)
                let isBase = currency == baseCurrency

                Button(action: {
                    toggleCurrency(currency)
                }) {
                    HStack(spacing: 5) {
                        Text(currency.symbol)
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(isSelected ? Color.amber : theme.textSecondary)

                        Text(currency.rawValue)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)

                        if isBase {
                            Text("Base")
                                .font(.system(size: 8, weight: .bold))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.amber.opacity(0.2))
                                .foregroundStyle(Color.amber)
                                .cornerRadius(3)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isSelected ? theme.selectionBackground : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isSelected ? Color.amber : theme.cardBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func toggleCurrency(_ currency: CurrencyCode) {
        if activeCurrencies.contains(currency) {
            // Cannot deselect if it is the base currency or the only remaining currency
            if currency != baseCurrency && activeCurrencies.count > 1 {
                activeCurrencies.remove(currency)
            }
        } else {
            activeCurrencies.insert(currency)
        }
    }
}
