import SwiftUI
import FirredCore

/// Table of holdings queued for user review with bulk-action buttons.
public struct ReviewTableView: View {
    @Bindable public var store: OnboardingStore
    @Environment(\.colorScheme) var colorScheme

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Review Extracted Holdings")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(theme.textPrimary)

                    Text("\(store.reviewQueue.count) holdings need classification confirmation")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.textSecondary)
                }

                Spacer()

                // Bulk Action Buttons
                HStack(spacing: 8) {
                    Button(action: { store.bulkAcceptLooksRight() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Looks Right")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.emerald)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)

                    Button(action: { store.bulkAcceptKeepAsOther() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "questionmark.circle")
                            Text("Keep as Other")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .insetPanel()
                    }
                    .buttonStyle(.plain)
                }
            }

            // Column headers
            HStack(spacing: 12) {
                Text("Conf")
                    .frame(width: 32)
                Text("Instrument")
                    .frame(minWidth: 140, alignment: .leading)
                Spacer()
                Text("Value")
                    .frame(width: 100, alignment: .trailing)
                Text("Category")
                    .frame(width: 160, alignment: .leading)
            }
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, 10)

            // Holdings list
            ScrollView {
                VStack(spacing: 6) {
                    ForEach($store.reviewQueue) { $item in
                        ReviewItemView(item: $item)
                    }
                }
            }
            .frame(maxHeight: 280)
        }
    }
}
