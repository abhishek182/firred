import Foundation
import Security

public enum DataStoreError: Error, Equatable, Sendable {
    /// The encrypted file exists but its key is not in the Keychain.
    case keyMissing
    /// The Keychain refused access or failed.
    case keychain(OSStatus)
    /// The file is damaged, was tampered with, or does not match its key.
    case unreadable
    /// The file was written by a newer version of Firred.
    case newerVersion
    /// A plain JSON file from an older version could not be read, so nothing was migrated.
    case legacyFileUnreadable(String)
    /// The file read back from disk differs from what was written.
    case verificationFailed
    /// A save was attempted before existing data was loaded.
    case notLoaded
    case notABackup
    case wrongPassphraseOrDamaged
    case passphraseTooShort
}

extension DataStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .keyMissing:
            return "The key that unlocks your data isn't in this Mac's Keychain."
        case .keychain(let status):
            let detail = SecCopyErrorMessageString(status, nil) as String? ?? "error \(status)"
            return "Firred couldn't use its Keychain key: \(detail)"
        case .unreadable:
            return "The data file is damaged or doesn't match its Keychain key."
        case .newerVersion:
            return "This data was saved by a newer version of Firred. Update Firred to open it."
        case .legacyFileUnreadable(let name):
            return "\(name), saved by an earlier version, couldn't be read. Your files haven't been changed."
        case .verificationFailed:
            return "The saved file didn't match what was written."
        case .notLoaded:
            return "Existing data hasn't been opened, so nothing was saved over it."
        case .notABackup:
            return "This file isn't a Firred backup."
        case .wrongPassphraseOrDamaged:
            return "The passphrase is wrong or the backup is damaged."
        case .passphraseTooShort:
            return "Use a passphrase of at least \(BackupFile.minimumPassphraseLength) characters."
        }
    }
}
