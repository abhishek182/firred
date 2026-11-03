import SwiftUI
import FirredCore

/// Step 1: Profile & Currencies — collects name, age, home country, and investment currencies.
public struct OnboardingStep1View: View {
    @Bindable public var store: OnboardingStore
    @Environment(\.colorScheme) var colorScheme

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 20) {
            // Name
            VStack(alignment: .leading, spacing: 6) {
                Text("Your Name")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textSecondary)
                TextField("e.g. Abhishek", text: $store.draft.name)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(theme.textPrimary)
                    .padding(10)
                    .insetPanel()
            }

            // Age
            VStack(alignment: .leading, spacing: 6) {
                Text("Current Age")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textSecondary)
                HStack {
                    Stepper(value: $store.draft.currentAge, in: 18...80) {
                        Text("\(store.draft.currentAge)")
                            .font(.system(size: 28, weight: .black, design: .monospaced))
                            .foregroundStyle(theme.textPrimary)
                    }
                    Text("years old")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.textSecondary)
                }
            }

            // Home Country
            VStack(alignment: .leading, spacing: 6) {
                Text("Home Country & Jurisdiction")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textSecondary)
                Picker("", selection: Binding(
                    get: { store.draft.homeCountry },
                    set: { newCountry in
                        store.draft.updateHomeCountry(newCountry)
                    }
                )) {
                    ForEach(CountryJurisdiction.allCases.filter { $0 != .global }) { country in
                        HStack(spacing: 6) {
                            Text(country.flagEmoji)
                            Text(country.displayName)
                        }
                        .tag(country)
                    }
                }
                .pickerStyle(.menu)
                .font(.system(size: 13, weight: .medium))
                .padding(6)
                .insetPanel()
            }

            // Investment Currencies
            VStack(alignment: .leading, spacing: 8) {
                Text("Investment Currencies")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.textSecondary)

                Text("Select all currencies your investments are denominated in. Your home currency is pre-selected.")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)

                CurrencyChipGridView(
                    activeCurrencies: $store.draft.activeCurrencies,
                    baseCurrency: store.draft.baseCurrency
                )
            }

            Spacer()
        }
    }
}
