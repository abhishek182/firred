import SwiftUI
import Observation
import FirredCore

public enum OnboardingStep: Int, CaseIterable, Identifiable {
    case profile = 1
    case spending = 2
    case statements = 3

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .profile: return "Profile & Currencies"
        case .spending: return "Spending & Longevity"
        case .statements: return "Import Statements"
        }
    }

    public var subtitle: String {
        switch self {
        case .profile: return "Define your base residency and asset currency split"
        case .spending: return "Set your annual spending baseline and portfolio horizon"
        case .statements: return "Drop your account statements or broker exports"
        }
    }
}

public enum ExtractionPhase: Sendable, Equatable {
    case dropZone
    case extracting
    case review
    case completed
}

public struct StagedStatementFile: Identifiable, Sendable, Equatable {
    public var id: UUID = UUID()
    public var url: URL
    public var fileName: String
    public var fileExtension: String
    public var fileSize: Int64
    public var isPDF: Bool
    public var password: String = ""
    public var isPasswordProtected: Bool = false

    public var detectedFormatBadge: String {
        switch fileExtension.lowercased() {
        case "pdf": return "PDF"
        case "csv": return "CSV"
        case "xlsx": return "XLSX"
        case "txt": return "TXT"
        default: return fileExtension.uppercased()
        }
    }
}

public struct ReviewHoldingItem: Identifiable, Sendable, Equatable {
    public var id: UUID = UUID()
    public var symbol: String
    public var name: String
    public var sourceFileName: String
    public var quantity: Decimal
    public var value: Decimal
    public var currency: CurrencyCode
    public var suggestedCategory: InstrumentCategory
    public var selectedCategory: InstrumentCategory
    public var confidence: Double
    public var sourceRow: String

    public init(
        id: UUID = UUID(),
        symbol: String,
        name: String,
        sourceFileName: String,
        quantity: Decimal,
        value: Decimal,
        currency: CurrencyCode,
        suggestedCategory: InstrumentCategory,
        selectedCategory: InstrumentCategory? = nil,
        confidence: Double,
        sourceRow: String
    ) {
        self.id = id
        self.symbol = symbol
        self.name = name
        self.sourceFileName = sourceFileName
        self.quantity = quantity
        self.value = value
        self.currency = currency
        self.suggestedCategory = suggestedCategory
        self.selectedCategory = selectedCategory ?? suggestedCategory
        self.confidence = confidence
        self.sourceRow = sourceRow
    }
}

@Observable
@MainActor
public final class OnboardingStore {
    public var currentStep: OnboardingStep = .profile
    public var draft: OnboardingDraft = OnboardingDraft()

    // Step 3 state
    public var stagedFiles: [StagedStatementFile] = []
    public var extractionPhase: ExtractionPhase = .dropZone
    public var extractionProgress: Double = 0.0
    public var extractionStatusText: String = ""
    public var importedAccounts: [Account] = []
    public var reviewQueue: [ReviewHoldingItem] = []
    public var errorMessage: String? = nil

    private let router = StatementParserRouter()

    public init() {}

    // MARK: - Navigation

    public func canProceed() -> Bool {
        switch currentStep {
        case .profile:
            return draft.isStep1Valid
        case .spending:
            return draft.isStep2Valid
        case .statements:
            return extractionPhase == .completed || stagedFiles.isEmpty
        }
    }

    public func nextStep() {
        if let next = OnboardingStep(rawValue: currentStep.rawValue + 1) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                currentStep = next
            }
        }
    }

    public func previousStep() {
        if let prev = OnboardingStep(rawValue: currentStep.rawValue - 1) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                currentStep = prev
            }
        }
    }

    /// Whether staged files exist that haven't been extracted yet.
    public var hasUnextractedFiles: Bool {
        !stagedFiles.isEmpty && extractionPhase == .dropZone
    }

    // MARK: - Staged Files Management

    public func addFiles(_ urls: [URL]) {
        for url in urls {
            // Start security-scoped access for sandbox URLs (drag & drop)
            let didAccess = url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }

            let ext = url.pathExtension.lowercased()
            guard ["pdf", "csv", "xlsx", "txt"].contains(ext) else { continue }
            if stagedFiles.contains(where: { $0.url == url }) { continue }

            // Read file data immediately while we have security-scoped access
            // so we don't lose sandbox permission later during async extraction
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
            let isPDF = ext == "pdf"

            // Copy file to a stable temp location we always have access to
            let stableURL = copyToStagingDirectory(url)

            stagedFiles.append(StagedStatementFile(
                url: stableURL,
                fileName: url.lastPathComponent,
                fileExtension: ext,
                fileSize: size,
                isPDF: isPDF,
                password: "",
                isPasswordProtected: isPDF // Prompt for password if PDF
            ))
        }
    }

    /// Copies a file to a staging directory inside Application Support/Firred/staging/
    /// to ensure we retain read access regardless of sandbox scoping.
    private func copyToStagingDirectory(_ sourceURL: URL) -> URL {
        let stagingDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Firred", isDirectory: true)
            .appendingPathComponent("staging", isDirectory: true)
        try? FileManager.default.createDirectory(at: stagingDir, withIntermediateDirectories: true)

        let destURL = stagingDir.appendingPathComponent(UUID().uuidString + "_" + sourceURL.lastPathComponent)
        do {
            // Start security-scoped access for the source
            let didAccess = sourceURL.startAccessingSecurityScopedResource()
            defer { if didAccess { sourceURL.stopAccessingSecurityScopedResource() } }
            try FileManager.default.copyItem(at: sourceURL, to: destURL)
            return destURL
        } catch {
            // If copy fails, return the original URL and hope for the best
            print("[Firred] Failed to copy staged file: \(error.localizedDescription)")
            return sourceURL
        }
    }

    public func removeFile(id: UUID) {
        stagedFiles.removeAll { $0.id == id }
    }

    public func setPassword(for fileId: UUID, password: String) {
        if let idx = stagedFiles.firstIndex(where: { $0.id == fileId }) {
            stagedFiles[idx].password = password
        }
    }

    // MARK: - Extraction Pipeline

    public func runExtraction(extractor: GemmaStatementExtractor) async {
        guard !stagedFiles.isEmpty else { return }

        extractionPhase = .extracting
        extractionProgress = 0.05
        extractionStatusText = "Inspecting statement formats..."
        errorMessage = nil

        var newAccounts: [Account] = []
        var queuedItems: [ReviewHoldingItem] = []

        let activeCurrencies = Array(draft.activeCurrencies)
        let stepIncrement = 0.85 / Double(stagedFiles.count)

        for (fileIdx, file) in stagedFiles.enumerated() {
            extractionStatusText = "Analyzing \(file.fileName)..."

            var parsedDeterministically = false

            // Stage 1: Deterministic parsers via StatementParserRouter
            do {
                let password = file.password.trimmingCharacters(in: .whitespaces).isEmpty ? nil : file.password
                let result = try router.parseFile(at: file.url, password: password, activeCurrencies: activeCurrencies)

                if result.totalHoldingCount > 0 && result.format != .genericCSV {
                    for parsedAcc in result.accounts {
                        newAccounts.append(parsedAcc.toAccount())
                    }
                    parsedDeterministically = true
                } else if result.totalHoldingCount > 0 && result.format == .genericCSV {
                    // Generic CSV matched with 1.0 confidence
                    for parsedAcc in result.accounts {
                        newAccounts.append(parsedAcc.toAccount())
                    }
                    parsedDeterministically = true
                }
            } catch {
                // If deterministic parsing failed or password error, fall through to Gemma
                print("[Firred] Deterministic parse failed for \(file.fileName): \(error.localizedDescription)")
            }

            // Stage 2: Gemma extractor fallback if format unrecognized or generic
            if !parsedDeterministically {
                extractionStatusText = "Categorizing holdings with local Gemma AI..."

                var rawText = ""
                if file.isPDF {
                    let cams = CAMSCASPDFParser()
                    rawText = (try? cams.extractTextFromPDF(fileURL: file.url, password: file.password)) ?? ""
                } else {
                    rawText = (try? String(contentsOf: file.url, encoding: .utf8)) ?? ""
                }

                if !rawText.isEmpty {
                    do {
                        let aiAccounts = try await extractor.extractAccounts(from: rawText, currencies: activeCurrencies)

                        for aiAcc in aiAccounts {
                            var acceptedHoldings: [Holding] = []

                            // Stage 3: Confidence threshold routing
                            for aiHolding in aiAcc.holdings {
                                if aiHolding.confidence >= 0.70 {
                                    // Auto-accepted
                                    acceptedHoldings.append(aiHolding.toParsedHolding().toHolding())
                                } else if aiHolding.confidence >= 0.30 {
                                    // Queued for user review
                                    queuedItems.append(ReviewHoldingItem(
                                        symbol: aiHolding.symbol,
                                        name: aiHolding.name,
                                        sourceFileName: file.fileName,
                                        quantity: aiHolding.quantity,
                                        value: aiHolding.value,
                                        currency: aiHolding.currency,
                                        suggestedCategory: aiHolding.suggestedCategory,
                                        confidence: aiHolding.confidence,
                                        sourceRow: aiHolding.sourceRow
                                    ))
                                } else {
                                    // Under 0.30: accepted silently into .other
                                    let otherHolding = aiHolding.toParsedHolding(effectiveCategory: .other).toHolding()
                                    acceptedHoldings.append(otherHolding)
                                }
                            }

                            if !acceptedHoldings.isEmpty {
                                newAccounts.append(Account(
                                    name: aiAcc.accountName,
                                    institution: aiAcc.institution,
                                    jurisdiction: aiAcc.jurisdiction,
                                    nativeCurrency: aiAcc.nativeCurrency,
                                    primaryCategory: acceptedHoldings.first?.category ?? .other,
                                    liquidityTier: .standardT3,
                                    isLiquidForFIRE: true,
                                    holdings: acceptedHoldings
                                ))
                            }
                        }
                    } catch {
                        // AI extraction failed on this file — report to user
                        print("[Firred] AI extraction failed for \(file.fileName): \(error.localizedDescription)")
                        errorMessage = "AI extraction failed for \(file.fileName): \(error.localizedDescription)"
                    }
                }
            }

            extractionProgress = 0.10 + Double(fileIdx + 1) * stepIncrement
        }

        importedAccounts.append(contentsOf: newAccounts)
        reviewQueue.append(contentsOf: queuedItems)
        extractionProgress = 1.0

        if !reviewQueue.isEmpty {
            extractionStatusText = "Review required for \(reviewQueue.count) holdings"
            extractionPhase = .review
        } else {
            extractionStatusText = "Import complete! \(importedAccounts.count) accounts extracted."
            extractionPhase = .completed
        }
    }

    // MARK: - Review Actions

    public func bulkAcceptLooksRight() {
        guard !reviewQueue.isEmpty else {
            extractionPhase = .completed
            return
        }

        var holdingsByCurrency: [CurrencyCode: [Holding]] = [:]
        for item in reviewQueue {
            let cat = item.selectedCategory
            let price = item.quantity > 0 ? (item.value / item.quantity) : Decimal.zero
            let holding = Holding(
                symbolOrIdentifier: item.symbol,
                name: item.name,
                jurisdiction: cat.defaultJurisdiction,
                nativeCurrency: item.currency,
                category: cat,
                quantity: item.quantity,
                averageCostBasisNative: price,
                currentPriceNative: price,
                lastPriceUpdate: Date()
            )
            holdingsByCurrency[item.currency, default: []].append(holding)
        }

        for (curr, holdings) in holdingsByCurrency {
            let jurisdiction: CountryJurisdiction = curr == .inr ? .india : .unitedStates
            let account = Account(
                name: "Reviewed Holdings (\(curr.rawValue))",
                institution: "Imported Statements",
                jurisdiction: jurisdiction,
                nativeCurrency: curr,
                primaryCategory: holdings.first?.category ?? .other,
                liquidityTier: .standardT3,
                isLiquidForFIRE: true,
                holdings: holdings
            )
            importedAccounts.append(account)
        }

        reviewQueue.removeAll()
        extractionPhase = .completed
    }

    public func bulkAcceptKeepAsOther() {
        for idx in reviewQueue.indices {
            reviewQueue[idx].selectedCategory = .other
        }
        bulkAcceptLooksRight()
    }

    // MARK: - Finish Onboarding

    public func finishOnboarding(appStore: AppStore) async {
        // If user has staged files but hasn't extracted yet, auto-run extraction first
        if hasUnextractedFiles {
            let extractor = GemmaStatementExtractorImpl()
            await runExtraction(extractor: extractor)
        }

        let profile = draft.toUserProfile()
        appStore.completeOnboarding(profile: profile, importedAccounts: importedAccounts)
        cleanupStagingDirectory()
    }

    public func skipStatementsAndFinish(appStore: AppStore) {
        let profile = draft.toUserProfile()
        appStore.completeOnboarding(profile: profile, importedAccounts: [])
        cleanupStagingDirectory()
    }

    /// Removes the temporary staging directory after onboarding completes.
    private func cleanupStagingDirectory() {
        let stagingDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Firred", isDirectory: true)
            .appendingPathComponent("staging", isDirectory: true)
        try? FileManager.default.removeItem(at: stagingDir)
    }
}
