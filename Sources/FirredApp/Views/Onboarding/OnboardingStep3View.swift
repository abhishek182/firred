import SwiftUI
import FirredCore

/// Step 3: Import Statements — three sub-phases: drop zone, extraction progress, review.
public struct OnboardingStep3View: View {
    @Bindable public var store: OnboardingStore

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {

        VStack(spacing: 16) {
            switch store.extractionPhase {
            case .dropZone:
                DropZoneView(store: store)

                if !store.stagedFiles.isEmpty {
                    Button(action: {
                        Task {
                            let extractor = GemmaStatementExtractorImpl()
                            await store.runExtraction(extractor: extractor)
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                            Text("Extract & Import")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            Color.accentColor
                        )
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }

            case .extracting:
                ExtractionProgressView(
                    progress: store.extractionProgress,
                    statusText: store.extractionStatusText
                )

            case .review:
                ReviewTableView(store: store)

            case .completed:
                completedView()
            }

            // Error message
            if let error = store.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(StatusTone.negative.color)
                    Text(error)
                        .font(.system(size: 11))
                        .foregroundStyle(StatusTone.negative.color)
                }
                .padding(10)
                .background(StatusTone.negative.color.opacity(0.08))
                .cornerRadius(8)
            }
        }
    }

    @ViewBuilder
    private func completedView() -> some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 40))
                .foregroundStyle(StatusTone.positive.color)

            Text("Import Complete!")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.primary)

            if !store.importedAccounts.isEmpty {
                Text("\(store.importedAccounts.count) accounts with \(totalHoldings) holdings imported successfully")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("No accounts imported. You can add them manually later.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    private var totalHoldings: Int {
        store.importedAccounts.reduce(0) { $0 + $1.holdings.count }
    }
}
