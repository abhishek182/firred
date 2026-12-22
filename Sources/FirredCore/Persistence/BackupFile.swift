import CommonCrypto
import CryptoKit
import Foundation

/// A portable backup encrypted with a passphrase, so it opens on any Mac without the Keychain key.
///
/// Layout: 8-byte magic (`FIRBAK` + 2-digit format version), big-endian UInt32 PBKDF2 rounds,
/// 16-byte salt, then the AES-GCM nonce, ciphertext and tag. Everything before the nonce is authenticated.
public enum BackupFile {
    public static let fileExtension = "firredbackup"
    public static let minimumPassphraseLength = 10

    static let magic = Data("FIRBAK01".utf8)
    static let defaultRounds: UInt32 = 600_000
    /// Limits what a crafted file can make the app compute.
    private static let maximumRounds: UInt32 = 10_000_000
    private static let saltLength = 16
    private static var headerLength: Int { magic.count + 4 + saltLength }

    public static func seal(_ snapshot: FirredSnapshot, passphrase: String) throws -> Data {
        try seal(snapshot, passphrase: passphrase, rounds: defaultRounds)
    }

    static func seal(_ snapshot: FirredSnapshot, passphrase: String, rounds: UInt32) throws -> Data {
        guard passphrase.count >= minimumPassphraseLength else { throw DataStoreError.passphraseTooShort }

        let salt = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) }
        let header = magic + withUnsafeBytes(of: rounds.bigEndian) { Data($0) } + salt
        let key = try deriveKey(passphrase: passphrase, salt: salt, rounds: rounds)
        let payload = try SnapshotDocument(snapshot: snapshot).encoded()
        let box = try AES.GCM.seal(payload, using: key, authenticating: header)
        guard let combined = box.combined else { throw DataStoreError.verificationFailed }
        return header + combined
    }

    public static func open(_ file: Data, passphrase: String) throws -> SnapshotDocument {
        guard file.starts(with: magic) else {
            throw file.starts(with: magic.prefix(6)) ? DataStoreError.newerVersion : DataStoreError.notABackup
        }
        guard file.count > headerLength else { throw DataStoreError.wrongPassphraseOrDamaged }

        let header = Data(file.prefix(headerLength))
        let rounds = header.dropFirst(magic.count).prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        guard (1...maximumRounds).contains(rounds) else { throw DataStoreError.wrongPassphraseOrDamaged }
        let key = try deriveKey(passphrase: passphrase, salt: Data(header.suffix(saltLength)), rounds: rounds)

        let payload: Data
        do {
            let box = try AES.GCM.SealedBox(combined: Data(file.dropFirst(headerLength)))
            payload = try AES.GCM.open(box, using: key, authenticating: header)
        } catch {
            throw DataStoreError.wrongPassphraseOrDamaged
        }
        return try SnapshotDocument.decode(payload)
    }

    private static func deriveKey(passphrase: String, salt: Data, rounds: UInt32) throws -> SymmetricKey {
        // The same accented passphrase can be typed as different code points.
        let password = passphrase.precomposedStringWithCanonicalMapping
        var derived = [UInt8](repeating: 0, count: 32)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            password, password.utf8.count,
            [UInt8](salt), salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            rounds,
            &derived, derived.count
        )
        guard status == Int32(kCCSuccess) else { throw DataStoreError.wrongPassphraseOrDamaged }
        return SymmetricKey(data: derived)
    }
}
