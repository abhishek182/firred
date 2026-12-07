import SwiftUI
import FirredCore

/// Step 2: Spending & Longevity — annual expenses, planning horizon, and advanced SWR/cushion settings.
public struct OnboardingStep2View: View {
    @Bindable public var store: OnboardingStore

    public init(store: OnboardingStore) {
        self.store = store
    }

    private var currencySymbol: String {
        store.draft.baseCurrency.symbol
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 20) {
            // Annual Expenses
            VStack(alignment: .leading, spacing: 6) {
                Text("Annual Essential Expenses (\(currencySymbol))")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.secondary)

                HStack(spacing: 8) {
                    Text(currencySymbol)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.accentColor)

                    TextField(
                        "e.g. 1800000",
                        value: $store.draft.annualExpenses,
                        format: .number
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.primary)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))

                // Live monthly preview
                let monthly = store.draft.monthlyExpenses
                Text("≈ \(currencySymbol) \(NSDecimalNumber(decimal: monthly).intValue.formatted()) / month")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(StatusTone.positive.color)
            }

            // Years Assets Must Last
            VStack(alignment: .leading, spacing: 6) {
                Text("Years Your Assets Must Last")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.secondary)

                HStack {
                    Stepper(value: $store.draft.yearsAssetsMustLast, in: 10...70) {
                        Text("\(store.draft.yearsAssetsMustLast)")
                            .font(.system(size: 28, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.primary)
                    }
                    Text("years")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.secondary)
                }

                // Until age N preview
                Text("Until age \(store.draft.lifeExpectancyAge)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(StatusTone.positive.color)
            }

            // Advanced Settings Disclosure
            DisclosureGroup(
                isExpanded: $store.draft.isAdvancedOpen
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    // Target SWR
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Target Safe Withdrawal Rate")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.secondary)

                        HStack {
                            Slider(value: $store.draft.targetSWRPercent, in: 2.0...5.0, step: 0.1)
                                .tint(Color.accentColor)
                            Text(String(format: "%.1f%%", store.draft.targetSWRPercent))
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.primary)
                                .frame(width: 50)
                        }
                        Text("3.0% – 3.5% recommended for 50+ year horizons")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.secondary)
                    }

                    // Cash Cushion
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cash Cushion Target")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.secondary)

                        HStack {
                            Stepper(value: $store.draft.cashCushionTargetMonths, in: 6...120, step: 6) {
                                Text("\(store.draft.cashCushionTargetMonths)")
                                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.primary)
                            }
                            Text("months of expenses")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.secondary)
                        }
                        Text("24–36 months recommended to absorb bear markets")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.secondary)
                    }
                }
                .padding(.top, 12)
            } label: {
                Text("Advanced SWR & Guardrail Settings")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.accentColor)
            }

            Spacer()
        }
    }
}
