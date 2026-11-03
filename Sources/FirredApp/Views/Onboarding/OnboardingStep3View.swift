import SwiftUI
import FirredCore

/// Step 3: Import Statements — three sub-phases: drop zone, extraction progress, review.
public struct OnboardingStep3View: View {
    @Bindable public var store: OnboardingStore
    @Environment(\.colorScheme) var colorScheme

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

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
                            LinearGradient(
                                colors: [Color.amber, Color(hex: "f97316")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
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
                completedView(theme: theme)
            }

            // Error message
            if let error = store.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color(hex: "ef4444"))
                    Text(error)
                        .font(.system(size: 11))
                        .foregroundStyle(Color(hex: "ef4444"))
                }
                .padding(10)
                .background(Color(hex: "ef4444").opacity(0.08))
                .cornerRadius(8)
            }
        }
    }

    @ViewBuilder
    private func completedView(theme: TactileTheme) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 40))
                .foregroundStyle(Color.emerald)

            Text("Import Complete!")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(theme.textPrimary)

            if !store.importedAccounts.isEmpty {
                Text("\(store.importedAccounts.count) accounts with \(totalHoldings) holdings imported successfully")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("No accounts imported. You can add them manually later.")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    private var totalHoldings: Int {
        store.importedAccounts.reduce(0) { $0 + $1.holdings.count }
    }
}
