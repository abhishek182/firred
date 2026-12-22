import CryptoKit
import XCTest
@testable import FirredCore

/// In-memory key, so tests never touch the real Keychain.
private final class TestKeyProvider: DataKeyProvider {
    var key: SymmetricKey?
    var readError: DataStoreError?

    func existingKey() throws -> SymmetricKey? {
        if let readError { throw readError }
        return key
    }

    func createKey() throws -> SymmetricKey {
        let new = SymmetricKey(size: .bits256)
        key = new
        return new
    }

    func deleteKey() throws { key = nil }
}

final class EncryptedDataStoreTests: XCTestCase {
    private var directory: URL!
    private var keys: TestKeyProvider!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("firred-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        keys = TestKeyProvider()
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    private var dataFile: URL { directory.appendingPathComponent(EncryptedDataStore.fileName) }

    private func makeStore() -> EncryptedDataStore {
        EncryptedDataStore(directory: directory, keyProvider: keys)
    }

    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
    }

    private func makeSnapshot(balance: Decimal = Decimal(string: "12345678.91")!) -> FirredSnapshot {
        let account = Account(
            name: "Secret Savings", institution: "Test Bank", jurisdiction: .india, nativeCurrency: .inr,
            primaryCategory: .cashSavings, liquidityTier: .instant, manualBalanceNative: balance
        )
        let importId = UUID()
        return FirredSnapshot(
            profile: UserProfile(name: "Test Person", hasCompletedOnboarding: true),
            accounts: [account],
            withdrawals: [WithdrawalRecord(
                amountNative: Decimal(string: "0.1")!, currency: .usd, amountInBaseCurrency: Decimal(string: "8.35")!,
                sourceAccountId: account.id, sourceAccountName: account.name, sourceJurisdiction: .india,
                expenseType: .discretionary, category: "Travel"
            )],
            bankTransactions: [BankTransaction(
                accountId: account.id, accountName: account.name, date: Date(), narration: "UPI TEST",
                amountNative: 99, currency: .inr, amountInBaseCurrency: 99, direction: .debit,
                channel: .upi, spendCategory: .upiEveryday, statementImportId: importId
            )],
            statementImports: [StatementImportRecord(
                id: importId, accountId: account.id, accountName: account.name, statementMonth: Date(),
                fileName: "test.pdf", currency: .inr, totalSpendBase: 99, totalExcludedTransfersBase: 0,
                totalInflowsBase: 0, transactionCount: 1
            )]
        )
    }

    private func writeLegacy(_ snapshot: FirredSnapshot) throws {
        let encoder = JSONEncoder()
        func write<T: Encodable>(_ value: T, _ name: String) throws {
            try encoder.encode(value).write(to: directory.appendingPathComponent(name))
        }
        try write(snapshot.profile, "profile.json")
        try write(snapshot.accounts, "accounts.json")
        try write(snapshot.withdrawals, "withdrawals.json")
        try write(snapshot.bankTransactions, "bank_transactions.json")
        try write(snapshot.statementImports, "statement_imports.json")
    }

    private func assertThrows<T>(_ expected: DataStoreError, _ body: @autoclosure () throws -> T,
                                 file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertThrowsError(try body(), file: file, line: line) {
            XCTAssertEqual($0 as? DataStoreError, expected, file: file, line: line)
        }
    }

    // MARK: - Store

    func testFreshInstallLoadsNothingAndCreatesNoKey() throws {
        XCTAssertNil(try makeStore().load())
        XCTAssertNil(keys.key)
        XCTAssertEqual(try names(), [])
    }

    func testRoundTripAcrossLaunchesIsEncryptedOnDisk() throws {
        let snapshot = makeSnapshot()
        let store = makeStore()
        _ = try store.load()
        try store.save(snapshot)

        XCTAssertEqual(try makeStore().load(), snapshot)
        let bytes = try Data(contentsOf: dataFile)
        for secret in ["Secret Savings", "12345678", "Test Person", "UPI TEST"] {
            XCTAssertNil(bytes.range(of: Data(secret.utf8)), secret)
        }
        let mode = try FileManager.default.attributesOfItem(atPath: dataFile.path)[.posixPermissions] as? Int
        XCTAssertEqual(mode, 0o600)
    }

    func testTamperedFileIsRejectedAndNeverOverwritten() throws {
        let store = makeStore()
        _ = try store.load()
        try store.save(makeSnapshot())
        var bytes = try Data(contentsOf: dataFile)
        bytes[bytes.count - 20] ^= 1
        try bytes.write(to: dataFile)

        let reopened = makeStore()
        assertThrows(.unreadable, try reopened.load())
        assertThrows(.notLoaded, try reopened.save(makeSnapshot()))
        XCTAssertEqual(try Data(contentsOf: dataFile), bytes)
    }

    func testMissingKeyDoesNotCreateANewOne() throws {
        let store = makeStore()
        _ = try store.load()
        try store.save(makeSnapshot())
        keys.key = nil

        assertThrows(.keyMissing, try makeStore().load())
        XCTAssertNil(keys.key)
    }

    func testDeniedKeychainKeepsTheDataFile() throws {
        let snapshot = makeSnapshot()
        let store = makeStore()
        _ = try store.load()
        try store.save(snapshot)

        keys.readError = .keychain(-128)
        let denied = makeStore()
        assertThrows(.keychain(-128), try denied.load())
        assertThrows(.keychain(-128), try denied.replace(with: makeSnapshot(balance: 1)))
        XCTAssertEqual(try names(), [EncryptedDataStore.fileName])

        keys.readError = nil
        XCTAssertEqual(try denied.load(), snapshot)
    }

    func testReplaceSetsUnreadableFileAside() throws {
        let store = makeStore()
        _ = try store.load()
        try store.save(makeSnapshot())
        let original = try Data(contentsOf: dataFile)
        keys.key = nil

        let reopened = makeStore()
        XCTAssertThrowsError(try reopened.load())
        let restored = makeSnapshot(balance: 5)
        try reopened.replace(with: restored)

        XCTAssertEqual(try makeStore().load(), restored)
        let aside = try XCTUnwrap(names().first { $0.contains("unreadable") })
        XCTAssertEqual(try Data(contentsOf: directory.appendingPathComponent(aside)), original)
    }

    func testEraseRemovesFilesAndKeyButNothingElse() throws {
        try Data("x".utf8).write(to: directory.appendingPathComponent("keep.txt"))
        try writeLegacy(makeSnapshot())
        let store = makeStore()
        _ = try store.load()
        try store.erase()

        XCTAssertEqual(try names(), ["keep.txt"])
        XCTAssertNil(keys.key)
        try store.save(makeSnapshot())
        XCTAssertNotNil(try makeStore().load())
    }

    // MARK: - Migration

    func testMigratesPlainFilesThenRemovesThem() throws {
        let snapshot = makeSnapshot()
        try writeLegacy(snapshot)

        XCTAssertEqual(try makeStore().load(), snapshot)
        XCTAssertEqual(try names(), [EncryptedDataStore.fileName])
        XCTAssertEqual(try makeStore().load(), snapshot)
    }

    func testUnreadablePlainFileStopsMigrationAndKeepsEverything() throws {
        try writeLegacy(makeSnapshot())
        let accounts = directory.appendingPathComponent("accounts.json")
        try Data("[{".utf8).write(to: accounts)
        let before = try names()

        assertThrows(.legacyFileUnreadable("accounts.json"), try makeStore().load())
        XCTAssertEqual(try names(), before)
    }

    func testFailedKeyCreationKeepsPlainFiles() throws {
        try writeLegacy(makeSnapshot())
        let before = try names()
        keys.readError = .keychain(-128)

        assertThrows(.keychain(-128), try makeStore().load())
        XCTAssertEqual(try names(), before)
    }

    func testInterruptedMigrationCleansUpOnNextLoad() throws {
        let snapshot = makeSnapshot()
        try writeLegacy(snapshot)
        _ = try makeStore().load()
        try writeLegacy(snapshot)

        XCTAssertEqual(try makeStore().load(), snapshot)
        XCTAssertEqual(try names(), [EncryptedDataStore.fileName])
    }

    func testPlainFilesThatDifferFromTheStoreAreKept() throws {
        let snapshot = makeSnapshot()
        try writeLegacy(snapshot)
        _ = try makeStore().load()
        try writeLegacy(makeSnapshot(balance: 7))

        let store = makeStore()
        XCTAssertEqual(try store.load(), snapshot)
        XCTAssertEqual(store.plainTextFiles.count, 5)
    }

    // MARK: - Schema version

    func testNewerSchemaIsRefused() throws {
        var document = SnapshotDocument(snapshot: makeSnapshot())
        document.schemaVersion = SnapshotDocument.currentSchemaVersion + 1
        assertThrows(.newerVersion, try SnapshotDocument.decode(document.encoded()))
    }

    // MARK: - Backups

    func testBackupRoundTripNeedsThePassphrase() throws {
        let snapshot = makeSnapshot()
        let backup = try BackupFile.seal(snapshot, passphrase: "correct horse", rounds: 1_000)

        XCTAssertEqual(try BackupFile.open(backup, passphrase: "correct horse").snapshot, snapshot)
        XCTAssertNil(backup.range(of: Data("Secret Savings".utf8)))
        assertThrows(.wrongPassphraseOrDamaged, try BackupFile.open(backup, passphrase: "wrong horse"))
    }

    func testBackupAcceptsEquivalentUnicodePassphrase() throws {
        let backup = try BackupFile.seal(makeSnapshot(), passphrase: "caf\u{E9} caf\u{E9} ok", rounds: 1_000)
        XCTAssertNoThrow(try BackupFile.open(backup, passphrase: "cafe\u{301} cafe\u{301} ok"))
    }

    func testBackupRejectsBadInput() throws {
        let snapshot = makeSnapshot()
        assertThrows(.passphraseTooShort, try BackupFile.seal(snapshot, passphrase: "short"))
        assertThrows(.notABackup, try BackupFile.open(Data("hello".utf8), passphrase: "correct horse"))
        assertThrows(.wrongPassphraseOrDamaged, try BackupFile.open(BackupFile.magic, passphrase: "correct horse"))

        var tampered = try BackupFile.seal(snapshot, passphrase: "correct horse", rounds: 1_000)
        tampered[15] ^= 1
        assertThrows(.wrongPassphraseOrDamaged, try BackupFile.open(tampered, passphrase: "correct horse"))
    }
}
