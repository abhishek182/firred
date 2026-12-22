import CryptoKit
import Foundation
import Security

/// Holds the 256-bit key that encrypts the data file.
public protocol DataKeyProvider {
    /// Returns nil only when no key is stored. Throws when a key may exist but can't be read.
    func existingKey() throws -> SymmetricKey?
    func createKey() throws -> SymmetricKey
    func deleteKey() throws
}

/// Keeps the data key in the user's login Keychain.
///
/// The data protection Keychain needs a signed app with an entitlement, which a SwiftPM executable lacks.
/// macOS ties login Keychain access to the app's code signature, so an unsigned rebuild asks again.
public struct KeychainKeyProvider: DataKeyProvider {
    private let service: String
    private let account: String

    public init(service: String = "app.firred.datastore", account: String = "data-key-v1") {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    public func existingKey() throws -> SymmetricKey? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw DataStoreError.keychain(status) }
        guard let data = item as? Data, data.count == 32 else { throw DataStoreError.keychain(errSecDecode) }
        return SymmetricKey(data: data)
    }

    public func createKey() throws -> SymmetricKey {
        let key = SymmetricKey(size: .bits256)
        var attributes = baseQuery
        attributes[kSecAttrLabel as String] = "Firred data key"
        attributes[kSecValueData as String] = key.withUnsafeBytes { Data($0) }

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw DataStoreError.keychain(status) }
        return key
    }

    public func deleteKey() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw DataStoreError.keychain(status)
        }
    }
}
