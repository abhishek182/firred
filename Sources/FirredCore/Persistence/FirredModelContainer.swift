import Foundation
import SwiftData

/// Factory and manager for the local SwiftData SQLite model container.
public final class FirredModelContainer: Sendable {
    /// Configures and returns the application's persistent ModelContainer.
    /// - Parameter inMemory: If true, uses an in-memory database (useful for unit tests and previews).
    public static func create(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([])

        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(
                isStoredInMemoryOnly: true
            )
        } else {
            let appSupportURL = FileManager.default.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first ?? URL(fileURLWithPath: NSTemporaryDirectory())

            let firredDir = appSupportURL.appendingPathComponent("Firred", isDirectory: true)
            try? FileManager.default.createDirectory(at: firredDir, withIntermediateDirectories: true)

            let storeURL = firredDir.appendingPathComponent("firred.store")
            configuration = ModelConfiguration(
                url: storeURL,
                allowsSave: true,
                cloudKitDatabase: .none
            )
        }

        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
