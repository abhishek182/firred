import SwiftUI
import FirredCore

/// Multi-select chip grid for selecting active investment holding currencies.
public struct CurrencyChipGridView: View {
    @Binding public var activeCurrencies: Set<CurrencyCode>
    public let baseCurrency: CurrencyCode

    public init(activeCurrencies: Binding<Set<CurrencyCode>>, baseCurrency: CurrencyCode) {
        self._activeCurrencies = activeCurrencies
        self.baseCurrency = baseCurrency
    }

    public var body: some View {

        HStack(spacing: 8) {
            ForEach(CurrencyCode.allCases) { currency in
                let isSelected = activeCurrencies.contains(currency)
                let isBase = currency == baseCurrency

                Button(action: {
                    toggleCurrency(currency)
                }) {
                    HStack(spacing: 5) {
                        Text(currency.symbol)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)

                        Text(currency.rawValue)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? Color.primary : Color.secondary)

                        if isBase {
                            Text("Base")
                                .font(.system(size: 8, weight: .bold))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.accentColor.opacity(0.2))
                                .foregroundStyle(Color.accentColor)
                                .cornerRadius(3)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isSelected ? Color.accentColor.opacity(0.12) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isSelected ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: 1)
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
