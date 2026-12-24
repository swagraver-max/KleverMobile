import Foundation
import Combine
import Security

final class PasswordStore: ObservableObject {
    static let shared = PasswordStore()

    @Published var items: [SavedPassword] = []

    private let service = "com.example.klever.passwords"
    private let account = "vault"

    private init() {
        load()
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    func load() {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let decoded = try? JSONDecoder().decode([SavedPassword].self, from: data) else {
            items = []
            return
        }
        items = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        let attributes: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    func add(site: String, login: String, password: String) {
        let entry = SavedPassword(site: site, login: login, password: password, date: Date())
        items.insert(entry, at: 0)
        persist()
    }

    func delete(_ id: UUID) {
        items.removeAll(where: { $0.id == id })
        persist()
    }
}
