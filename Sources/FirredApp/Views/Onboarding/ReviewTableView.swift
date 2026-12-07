import SwiftUI
import FirredCore

/// Table of holdings queued for user review with bulk-action buttons.
public struct ReviewTableView: View {
    @Bindable public var store: OnboardingStore

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Review Extracted Holdings")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.primary)

                    Text("\(store.reviewQueue.count) holdings need classification confirmation")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.secondary)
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
                        .background(StatusTone.positive.color)
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)

                    Button(action: { store.bulkAcceptKeepAsOther() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "questionmark.circle")
                            Text("Keep as Other")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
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
            .foregroundStyle(Color.secondary)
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
