import Foundation

/// Everything Firred persists, saved and loaded as one unit.
public struct FirredSnapshot: Codable, Sendable, Equatable {
    public var profile: UserProfile
    public var accounts: [Account]
    public var withdrawals: [WithdrawalRecord]
    public var bankTransactions: [BankTransaction]
    public var statementImports: [StatementImportRecord]

    public init(
        profile: UserProfile,
        accounts: [Account] = [],
        withdrawals: [WithdrawalRecord] = [],
        bankTransactions: [BankTransaction] = [],
        statementImports: [StatementImportRecord] = []
    ) {
        self.profile = profile
        self.accounts = accounts
        self.withdrawals = withdrawals
        self.bankTransactions = bankTransactions
        self.statementImports = statementImports
    }
}

/// Versioned JSON payload that goes inside the encrypted store and inside backups.
///
/// Adding a field with a default (`decodeIfPresent`) needs no version bump. Bump `currentSchemaVersion`
/// when older data needs converting, and add a case to `decode(_:)` that reads the old shape.
public struct SnapshotDocument: Codable, Sendable, Equatable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var savedAt: Date
    public var snapshot: FirredSnapshot

    public init(snapshot: FirredSnapshot, savedAt: Date = Date()) {
        self.schemaVersion = Self.currentSchemaVersion
        self.savedAt = savedAt
        self.snapshot = snapshot
    }

    public func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    public static func decode(_ data: Data) throws -> SnapshotDocument {
        struct VersionProbe: Decodable { let schemaVersion: Int }

        let decoder = JSONDecoder()
        guard let version = try? decoder.decode(VersionProbe.self, from: data).schemaVersion else {
            throw DataStoreError.unreadable
        }
        switch version {
        case currentSchemaVersion:
            do {
                return try decoder.decode(SnapshotDocument.self, from: data)
            } catch {
                throw DataStoreError.unreadable
            }
        case let newer where newer > currentSchemaVersion:
            throw DataStoreError.newerVersion
        default:
            throw DataStoreError.unreadable
        }
    }
}
