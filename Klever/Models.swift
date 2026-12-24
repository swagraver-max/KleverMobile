import Foundation

enum SearchEngine: String, CaseIterable, Codable, Identifiable {
    case google
    case yandex
    case ddg

    var id: String { rawValue }

    var title: String {
        switch self {
        case .google: return "Google"
        case .yandex: return "Яндекс"
        case .ddg: return "DuckDuckGo"
        }
    }

    var letter: String {
        switch self {
        case .google: return "G"
        case .yandex: return "Я"
        case .ddg: return "D"
        }
    }

    func searchURL(for query: String) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=?+ ")
        guard let q = query.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        switch self {
        case .google: return URL(string: "https://www.google.com/search?q=\(q)")
        case .yandex: return URL(string: "https://yandex.ru/search/?text=\(q)")
        case .ddg: return URL(string: "https://duckduckgo.com/?q=\(q)")
        }
    }
}

enum KleverTheme: String, CaseIterable, Codable, Identifiable {
    case violet
    case emerald
    case ocean
    case sunset

    var id: String { rawValue }

    var title: String {
        switch self {
        case .violet: return "Фиолетовая"
        case .emerald: return "Изумруд"
        case .ocean: return "Океан"
        case .sunset: return "Закат"
        }
    }

    var accentHex: UInt32 {
        switch self {
        case .violet: return 0xB79BFF
        case .emerald: return 0x3CE39A
        case .ocean: return 0x5CC8FF
        case .sunset: return 0xFF9D5C
        }
    }

    var accent2Hex: UInt32 {
        switch self {
        case .violet: return 0x7C5CFF
        case .emerald: return 0x17C98A
        case .ocean: return 0x2F8FFF
        case .sunset: return 0xFF5F8F
        }
    }

    var backgroundHex: UInt32 {
        switch self {
        case .violet: return 0x0B0814
        case .emerald: return 0x080C0B
        case .ocean: return 0x070D16
        case .sunset: return 0x140A0D
        }
    }

    var cardHex: UInt32 {
        switch self {
        case .violet: return 0x17112A
        case .emerald: return 0x0F1A16
        case .ocean: return 0x0E1B2C
        case .sunset: return 0x261318
        }
    }

    var inkHex: UInt32 {
        switch self {
        case .violet: return 0x160A33
        case .emerald: return 0x05261A
        case .ocean: return 0x04203A
        case .sunset: return 0x32130A
        }
    }
}

struct BrowserTab: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var urlString: String = ""
    var title: String = ""
    var isLoading: Bool = false
    var progress: Double = 0
    var canGoBack: Bool = false
    var canGoForward: Bool = false
    var isPrivate: Bool = false

    var host: String {
        guard let host = URL(string: urlString)?.host else { return "" }
        return host.replacingOccurrences(of: "www.", with: "")
    }

    var displayTitle: String {
        if !title.isEmpty { return title }
        if !urlString.isEmpty { return host.isEmpty ? urlString : host }
        return "Новая вкладка"
    }
}

struct HistoryEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var url: String
    var title: String
    var date: Date

    var host: String {
        guard let host = URL(string: url)?.host else { return url }
        return host.replacingOccurrences(of: "www.", with: "")
    }

    var displayTitle: String { title.isEmpty ? host : title }
}

struct Bookmark: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var url: String
    var title: String
    var date: Date

    var host: String {
        guard let host = URL(string: url)?.host else { return url }
        return host.replacingOccurrences(of: "www.", with: "")
    }

    var displayTitle: String { title.isEmpty ? host : title }
}

struct DownloadItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var filename: String
    var path: String
    var date: Date
    var size: Int64 = 0

    var sizeText: String {
        if size <= 0 { return "размер неизвестен" }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

enum BackgroundStyle: String, CaseIterable, Codable, Identifiable {
    case gradient
    case mountains
    case sakura
    case blossom
    case minecraft

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gradient: return "Градиент"
        case .mountains: return "Горы"
        case .sakura: return "Сакура"
        case .blossom: return "Цветение"
        case .minecraft: return "Minecraft"
        }
    }
}

struct CustomCodeRule: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var site: String = ""
    var css: String = ""
    var js: String = ""
    var enabled: Bool = true

    var hasCode: Bool {
        !css.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !js.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isGlobal: Bool {
        let value = site.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty || value == "*"
    }
}

struct SavedPassword: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var site: String
    var login: String
    var password: String
    var date: Date

    var displaySite: String {
        if let host = URL(string: site)?.host {
            return host.replacingOccurrences(of: "www.", with: "")
        }
        return site
    }
}

struct KleverSettings: Codable, Equatable {
    var theme: KleverTheme = .violet
    var searchEngine: SearchEngine = .google
    var desktopSite: Bool = false
    var desktopLayout: Bool = false
    var desktopScale: Double = 0.75
    var background: BackgroundStyle = .gradient
    var darkSites: Bool = true
    var liquidGlassEnabled: Bool = true
    var liquidGlassIntensity: Double = 0.6
    var liquidGlassGlow: Double = 0.5
    var customRules: [CustomCodeRule] = []
    var hasCompletedOnboarding: Bool = false

    enum CodingKeys: String, CodingKey {
        case theme
        case searchEngine
        case desktopSite
        case desktopLayout
        case desktopScale
        case background
        case darkSites
        case liquidGlassEnabled
        case liquidGlassIntensity
        case liquidGlassGlow
        case customRules
        case hasCompletedOnboarding
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        theme = try container.decodeIfPresent(KleverTheme.self, forKey: .theme) ?? .violet
        searchEngine = try container.decodeIfPresent(SearchEngine.self, forKey: .searchEngine) ?? .google
        desktopSite = try container.decodeIfPresent(Bool.self, forKey: .desktopSite) ?? false
        desktopLayout = try container.decodeIfPresent(Bool.self, forKey: .desktopLayout) ?? false
        desktopScale = try container.decodeIfPresent(Double.self, forKey: .desktopScale) ?? 0.75
        background = try container.decodeIfPresent(BackgroundStyle.self, forKey: .background) ?? .gradient
        darkSites = try container.decodeIfPresent(Bool.self, forKey: .darkSites) ?? true
        liquidGlassEnabled = try container.decodeIfPresent(Bool.self, forKey: .liquidGlassEnabled) ?? true
        liquidGlassIntensity = try container.decodeIfPresent(Double.self, forKey: .liquidGlassIntensity) ?? 0.6
        liquidGlassGlow = try container.decodeIfPresent(Double.self, forKey: .liquidGlassGlow) ?? 0.5
        customRules = try container.decodeIfPresent([CustomCodeRule].self, forKey: .customRules) ?? []
        // Existing installs (state without this key) should not see onboarding again.
        hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? true
    }
}

struct PersistedState: Codable {
    var tabs: [BrowserTab] = []
    var activeTabID: UUID?
    var history: [HistoryEntry] = []
    var bookmarks: [Bookmark] = []
    var downloads: [DownloadItem] = []
    var settings: KleverSettings = KleverSettings()
}

struct QuickLink: Identifiable {
    let id: String
    let title: String
    let url: String
    let icon: String

    static let defaults: [QuickLink] = [
        QuickLink(id: "yandex", title: "Яндекс", url: "https://ya.ru", icon: "BrandYandex"),
        QuickLink(id: "google", title: "Google", url: "https://www.google.com", icon: "BrandGoogle"),
        QuickLink(id: "youtube", title: "YouTube", url: "https://www.youtube.com", icon: "BrandYouTube"),
        QuickLink(id: "vk", title: "ВКонтакте", url: "https://vk.com", icon: "BrandVK"),
        QuickLink(id: "telegram", title: "Telegram", url: "https://web.telegram.org", icon: "BrandTelegram"),
        QuickLink(id: "wikipedia", title: "Википедия", url: "https://ru.m.wikipedia.org", icon: "BrandWikipedia"),
        QuickLink(id: "github", title: "GitHub", url: "https://github.com", icon: "BrandGitHub"),
        QuickLink(id: "habr", title: "Хабр", url: "https://habr.com", icon: "BrandHabr")
    ]
}
