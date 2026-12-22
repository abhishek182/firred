import CryptoKit
import Foundation

/// Loads and saves `FirredSnapshot` as one AES-GCM encrypted file, and migrates the plain JSON files
/// that earlier versions wrote.
///
/// File layout: 8-byte header (`FIRRED` + 2-digit format version, authenticated), then the AES-GCM
/// nonce, ciphertext and tag. The schema version of the contents is inside the encrypted payload.
public final class EncryptedDataStore {
    public static let fileName = "firred.data"
    static let header = Data("FIRRED01".utf8)
    private static let setAsidePrefix = "firred.data.unreadable-"

    private enum LegacyFile {
        static let profile = "profile.json"
        static let accounts = "accounts.json"
        static let withdrawals = "withdrawals.json"
        static let bankTransactions = "bank_transactions.json"
        static let statementImports = "statement_imports.json"
        static let all = [profile, accounts, withdrawals, bankTransactions, statementImports]
    }

    private let directory: URL
    private let keyProvider: any DataKeyProvider
    private let fileManager = FileManager.default
    private var cachedKey: SymmetricKey?
    /// Set once existing data has been read or deliberately replaced, so a failed load can never be saved over.
    private var isReady = false

    public init(directory: URL, keyProvider: any DataKeyProvider = KeychainKeyProvider()) {
        self.directory = directory
        self.keyProvider = keyProvider
    }

    private var fileURL: URL { directory.appendingPathComponent(Self.fileName) }
    private var fileExists: Bool { fileManager.fileExists(atPath: fileURL.path) }

    /// Unencrypted files from an earlier version that are still in the folder.
    public var plainTextFiles: [URL] {
        LegacyFile.all
            .map { directory.appendingPathComponent($0) }
            .filter { fileManager.fileExists(atPath: $0.path) }
    }

    // MARK: - Load and save

    /// Returns the saved data, or nil on a fresh install. Plain JSON files are migrated on first load.
    public func load() throws -> FirredSnapshot? {
        isReady = false
        let snapshot: FirredSnapshot?

        if fileExists {
            guard let key = try storedKey() else { throw DataStoreError.keyMissing }
            let saved = try SnapshotDocument.decode(Self.open(Data(contentsOf: fileURL), with: key)).snapshot
            // Left over when a migration was interrupted before cleanup. Files that differ from the
            // encrypted data may hold newer entries from an older build, so those stay.
            if !plainTextFiles.isEmpty, (try? readLegacyFiles()) == saved {
                removePlainTextFiles()
            }
            snapshot = saved
        } else if let legacy = try readLegacyFiles() {
            try write(legacy, with: try storedKey() ?? createKey())
            removePlainTextFiles()
            snapshot = legacy
        } else {
            snapshot = nil
        }

        isReady = true
        return snapshot
    }

    public func save(_ snapshot: FirredSnapshot) throws {
        guard isReady else { throw DataStoreError.notLoaded }
        if let key = try storedKey() {
            try write(snapshot, with: key)
        } else if fileExists {
            throw DataStoreError.keyMissing
        } else {
            try write(snapshot, with: createKey())
        }
    }

    /// Replaces all data with `snapshot`, for restoring a backup or starting over.
    /// A data file that couldn't be opened is renamed, not deleted.
    public func replace(with snapshot: FirredSnapshot) throws {
        let key = try storedKey() ?? createKey()
        var setAside: URL?
        if !isReady, fileExists {
            let destination = directory.appendingPathComponent(Self.setAsidePrefix + UUID().uuidString)
            try fileManager.moveItem(at: fileURL, to: destination)
            setAside = destination
        }
        do {
            try write(snapshot, with: key)
        } catch {
            if let setAside {
                try? fileManager.removeItem(at: fileURL)
                try? fileManager.moveItem(at: setAside, to: fileURL)
            }
            throw error
        }
        isReady = true
    }

    /// Deletes the data file, set-aside copies, old plain files and the key.
    public func erase() throws {
        let names = (try? fileManager.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names where name == Self.fileName
            || name.hasPrefix(Self.setAsidePrefix)
            || LegacyFile.all.contains(name) {
            try fileManager.removeItem(at: directory.appendingPathComponent(name))
        }
        isReady = true
        cachedKey = nil
        try keyProvider.deleteKey()
    }

    // MARK: - Key

    private func storedKey() throws -> SymmetricKey? {
        if let cachedKey { return cachedKey }
        cachedKey = try keyProvider.existingKey()
        return cachedKey
    }

    private func createKey() throws -> SymmetricKey {
        let key = try keyProvider.createKey()
        cachedKey = key
        return key
    }

    // MARK: - File format

    /// Writes atomically, then reads the file back and checks it decrypts to the same bytes.
    private func write(_ snapshot: FirredSnapshot, with key: SymmetricKey) throws {
        let payload = try SnapshotDocument(snapshot: snapshot).encoded()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try Self.seal(payload, with: key).write(to: fileURL, options: .atomic)
        try? fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
        guard try Self.open(Data(contentsOf: fileURL), with: key) == payload else {
            throw DataStoreError.verificationFailed
        }
    }

    private static func seal(_ payload: Data, with key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.seal(payload, using: key, authenticating: header)
        guard let combined = box.combined else { throw DataStoreError.verificationFailed }
        return header + combined
    }

    private static func open(_ file: Data, with key: SymmetricKey) throws -> Data {
        guard file.starts(with: header) else {
            throw file.starts(with: header.prefix(6)) ? DataStoreError.newerVersion : DataStoreError.unreadable
        }
        do {
            let box = try AES.GCM.SealedBox(combined: Data(file.dropFirst(header.count)))
            return try AES.GCM.open(box, using: key, authenticating: header)
        } catch {
            throw DataStoreError.unreadable
        }
    }

    // MARK: - Plain JSON from earlier versions

    /// Without a profile the earlier app started empty, so other files alone don't count as saved data.
    private func readLegacyFiles() throws -> FirredSnapshot? {
        guard let profile = try readLegacy(UserProfile.self, LegacyFile.profile) else { return nil }
        return FirredSnapshot(
            profile: profile,
            accounts: try readLegacy([Account].self, LegacyFile.accounts) ?? [],
            withdrawals: try readLegacy([WithdrawalRecord].self, LegacyFile.withdrawals) ?? [],
            bankTransactions: try readLegacy([BankTransaction].self, LegacyFile.bankTransactions) ?? [],
            statementImports: try readLegacy([StatementImportRecord].self, LegacyFile.statementImports) ?? []
        )
    }

    private func readLegacy<T: Decodable>(_ type: T.Type, _ name: String) throws -> T? {
        let url = directory.appendingPathComponent(name)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        do {
            return try JSONDecoder().decode(type, from: Data(contentsOf: url))
        } catch {
            throw DataStoreError.legacyFileUnreadable(name)
        }
    }

    private func removePlainTextFiles() {
        for url in plainTextFiles { try? fileManager.removeItem(at: url) }
    }
}
