import Foundation
#if canImport(MLXLMCommon) && canImport(MLXLLM)
import MLXLMCommon
import MLXLLM
#endif

/// Manages discovery, loading, and memory caching of on-device Gemma weights on Apple Silicon.
public actor GemmaModelManager {
    public static let shared = GemmaModelManager()

    public enum ModelState: Sendable, Equatable {
        case notInstalled
        case idle(URL)
        case loading(Double)
        case ready(URL)
        case failed(String)
    }

    private(set) public var state: ModelState = .notInstalled
    #if canImport(MLXLMCommon) && canImport(MLXLLM)
    private var modelContainer: ModelContainer?
    #endif

    private init() {
        if let url = Self.locateModelDirectory() {
            state = .idle(url)
        } else {
            state = .notInstalled
        }
    }

    /// Locates the bundled or local Gemma model directory.
    public static func locateModelDirectory() -> URL? {
        let fileManager = FileManager.default

        // 1. Check custom environment variable (ideal for local testing or custom model paths)
        if let envPath = ProcessInfo.processInfo.environment["FIRRED_GEMMA_MODEL_PATH"] {
            let envURL = URL(fileURLWithPath: envPath)
            if fileManager.fileExists(atPath: envURL.path) {
                return envURL
            }
        }

        // 2. Check bundled Application Resource directory
        if let resourceURL = Bundle.main.resourceURL {
            let bundledCandidate = resourceURL.appendingPathComponent("Models/gemma-2-2b-it-4bit")
            if fileManager.fileExists(atPath: bundledCandidate.path) {
                return bundledCandidate
            }
            let rootCandidate = resourceURL.appendingPathComponent("gemma-2-2b-it-4bit")
            if fileManager.fileExists(atPath: rootCandidate.path) {
                return rootCandidate
            }
        }

        // 3. Check App Support directory: ~/Library/Application Support/Firred/Models/gemma-2-2b-it-4bit
        if let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let appSupportCandidate = appSupport
                .appendingPathComponent("Firred")
                .appendingPathComponent("Models")
                .appendingPathComponent("gemma-2-2b-it-4bit")
            if fileManager.fileExists(atPath: appSupportCandidate.path) {
                return appSupportCandidate
            }
        }

        // 4. Check local workspace Resources/Models directory (for `swift run FirredApp` development builds)
        let workspaceCandidate = URL(fileURLWithPath: fileManager.currentDirectoryPath)
            .appendingPathComponent("Sources/FirredApp/Resources/Models/gemma-2-2b-it-4bit")
        if fileManager.fileExists(atPath: workspaceCandidate.path) {
            return workspaceCandidate
        }

        return nil
    }

    /// Returns whether the model files exist on disk.
    public var hasModelAvailable: Bool {
        Self.locateModelDirectory() != nil
    }

    #if canImport(MLXLMCommon) && canImport(MLXLLM)
    /// Loads or retrieves the active ModelContainer for on-device inference.
    public func getOrLoadModelContainer(progressHandler: (@Sendable (Double) -> Void)? = nil) async throws -> ModelContainer {
        if let existing = modelContainer {
            return existing
        }

        guard let modelDir = Self.locateModelDirectory() else {
            state = .notInstalled
            throw GemmaInferenceError.modelNotFound
        }

        state = .loading(0.0)
        let config = ModelConfiguration(directory: modelDir)

        do {
            let container = try await LLMModelFactory.shared.loadContainer(configuration: config) { progress in
                let fraction = progress.fractionCompleted
                progressHandler?(fraction)
            }
            self.modelContainer = container
            self.state = .ready(modelDir)
            return container
        } catch {
            self.state = .failed(error.localizedDescription)
            throw error
        }
    }
    #endif
}

public enum GemmaInferenceError: LocalizedError, Sendable {
    case modelNotFound
    case inferenceFailed(String)
    case outputParsingFailed

    public var errorDescription: String? {
        switch self {
        case .modelNotFound:
            return "Embedded Gemma model weights not found in app bundle or Application Support directory."
        case .inferenceFailed(let reason):
            return "Gemma inference failed: \(reason)"
        case .outputParsingFailed:
            return "Failed to parse structured JSON from Gemma output."
        }
    }
}
