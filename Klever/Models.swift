import Foundation

enum SearchEngine: String, CaseIterable, Codable, Identifiable {
    case google
    case yandex
    case ddg
    case bing
    case brave
    case ecosia

    var id: String { rawValue }

    var title: String {
        switch self {
        case .google: return "Google"
        case .yandex: return "Яндекс"
        case .ddg: return "DuckDuckGo"
        case .bing: return "Bing"
        case .brave: return "Brave"
        case .ecosia: return "Ecosia"
        }
    }

    var letter: String {
        switch self {
        case .google: return "G"
        case .yandex: return "Я"
        case .ddg: return "D"
        case .bing: return "B"
        case .brave: return "Br"
        case .ecosia: return "E"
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
        case .bing: return URL(string: "https://www.bing.com/search?q=\(q)")
        case .brave: return URL(string: "https://search.brave.com/search?q=\(q)")
        case .ecosia: return URL(string: "https://www.ecosia.org/search?q=\(q)")
        }
    }
}

enum KleverTheme: String, CaseIterable, Codable, Identifiable {
    case violet
    case emerald
    case ocean
    case sunset
    case rose
    case midnight
    case gold
    case crimson
    case coral
    case tangerine
    case honey
    case lime
    case forest
    case teal
    case cyan
    case sky
    case indigo
    case plum
    case magenta
    case sakura
    case terracotta
    case sand
    case graphite
    case mint

    var id: String { rawValue }

    var title: String {
        switch self {
        case .violet: return "Фиолетовая"
        case .emerald: return "Изумруд"
        case .ocean: return "Океан"
        case .sunset: return "Закат"
        case .rose: return "Рассвет"
        case .midnight: return "Полночь"
        case .gold: return "Осень"
        case .crimson: return "Багровый"
        case .coral: return "Коралл"
        case .tangerine: return "Мандарин"
        case .honey: return "Медовый"
        case .lime: return "Лайм"
        case .forest: return "Хвойный"
        case .teal: return "Бирюза"
        case .cyan: return "Бриз"
        case .sky: return "Небо"
        case .indigo: return "Индиго"
        case .plum: return "Слива"
        case .magenta: return "Фуксия"
        case .sakura: return "Сакура"
        case .terracotta: return "Терракота"
        case .sand: return "Песок"
        case .graphite: return "Графит"
        case .mint: return "Мята"
        }
    }

    var accentHex: UInt32 {
        switch self {
        case .violet: return 0xB79BFF
        case .emerald: return 0x3CE39A
        case .ocean: return 0x5CC8FF
        case .sunset: return 0xFF9D5C
        case .rose: return 0xFF8FC7
        case .midnight: return 0x8FB4FF
        case .gold: return 0xFFCC66
        case .crimson: return 0xFF6B81
        case .coral: return 0xFF8D7A
        case .tangerine: return 0xFFAB5E
        case .honey: return 0xF0C65A
        case .lime: return 0xB4E469
        case .forest: return 0x5FC787
        case .teal: return 0x4FD2C2
        case .cyan: return 0x5FD4EE
        case .sky: return 0x7BB6FF
        case .indigo: return 0x8F8CFF
        case .plum: return 0xC48BF0
        case .magenta: return 0xF08AE0
        case .sakura: return 0xFF9EC0
        case .terracotta: return 0xE0836A
        case .sand: return 0xD9B98A
        case .graphite: return 0x9AA7B8
        case .mint: return 0x7FE0C0
        }
    }

    var accent2Hex: UInt32 {
        switch self {
        case .violet: return 0x7C5CFF
        case .emerald: return 0x17C98A
        case .ocean: return 0x2F8FFF
        case .sunset: return 0xFF5F8F
        case .rose: return 0xC56BFF
        case .midnight: return 0x5F7DFF
        case .gold: return 0xFF9F43
        case .crimson: return 0xE0384F
        case .coral: return 0xE05A4F
        case .tangerine: return 0xE07A2A
        case .honey: return 0xCF9A2E
        case .lime: return 0x7EAE3C
        case .forest: return 0x2F8E5A
        case .teal: return 0x1E9D97
        case .cyan: return 0x2A9DC2
        case .sky: return 0x3B7FE0
        case .indigo: return 0x5B57D6
        case .plum: return 0x8D4FC4
        case .magenta: return 0xC04BB3
        case .sakura: return 0xE06093
        case .terracotta: return 0xB5513D
        case .sand: return 0xB08A54
        case .graphite: return 0x62707F
        case .mint: return 0x3AA98B
        }
    }

    var backgroundHex: UInt32 {
        switch self {
        case .violet: return 0x0B0814
        case .emerald: return 0x080C0B
        case .ocean: return 0x070D16
        case .sunset: return 0x140A0D
        default: return KleverTheme.darken(accent2Hex, 0.10)
        }
    }

    var cardHex: UInt32 {
        switch self {
        case .violet: return 0x17112A
        case .emerald: return 0x0F1A16
        case .ocean: return 0x0E1B2C
        case .sunset: return 0x261318
        default: return KleverTheme.darken(accent2Hex, 0.17)
        }
    }

    var inkHex: UInt32 {
        switch self {
        case .violet: return 0x160A33
        case .emerald: return 0x05261A
        case .ocean: return 0x04203A
        case .sunset: return 0x32130A
        default: return KleverTheme.darken(accent2Hex, 0.24)
        }
    }

    private static func darken(_ hex: UInt32, _ factor: Double) -> UInt32 {
        let r = UInt32(max(0, min(255, Double((hex >> 16) & 0xFF) * factor)))
        let g = UInt32(max(0, min(255, Double((hex >> 8) & 0xFF) * factor)))
        let b = UInt32(max(0, min(255, Double(hex & 0xFF) * factor)))
        return (r << 16) | (g << 8) | b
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
        return tabTitleFallback
    }

    private var tabTitleFallback: String {
        isPrivate ? "Приватная вкладка" : "Новая вкладка"
    }
}

struct ClosedTab: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let url: String
    let isPrivate: Bool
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
    var sourceURL: String? = nil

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
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gradient: return "Градиент"
        case .mountains: return "Горы"
        case .sakura: return "Сакура"
        case .blossom: return "Цветение"
        case .minecraft: return "Minecraft"
        case .custom: return "Своя"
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
    var customBackgroundFile: String = ""
    var customBackgroundLink: String = ""
    var pageZoom: Double = 1.0
    var bookmarksBar: Bool = true
    var optimizationEnabled: Bool = true
    var sleepAfterSeconds: Double = 300
    var sleepTabThreshold: Int = 5
    var plusPlan: String = "Free"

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
        case customBackgroundFile
        case customBackgroundLink
        case pageZoom
        case bookmarksBar
        case optimizationEnabled
        case sleepAfterSeconds
        case sleepTabThreshold
        case plusPlan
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
        customBackgroundFile = try container.decodeIfPresent(String.self, forKey: .customBackgroundFile) ?? ""
        customBackgroundLink = try container.decodeIfPresent(String.self, forKey: .customBackgroundLink) ?? ""
        pageZoom = try container.decodeIfPresent(Double.self, forKey: .pageZoom) ?? 1.0
        bookmarksBar = try container.decodeIfPresent(Bool.self, forKey: .bookmarksBar) ?? true
        optimizationEnabled = try container.decodeIfPresent(Bool.self, forKey: .optimizationEnabled) ?? true
        sleepAfterSeconds = try container.decodeIfPresent(Double.self, forKey: .sleepAfterSeconds) ?? 300
        sleepTabThreshold = try container.decodeIfPresent(Int.self, forKey: .sleepTabThreshold) ?? 5
        plusPlan = try container.decodeIfPresent(String.self, forKey: .plusPlan) ?? "Free"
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

enum KleverClock {
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM, HH:mm"
        return formatter
    }()

    static func dateText(_ date: Date) -> String {
        formatter.string(from: date)
    }

    static func greeting(_ date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<12: return "Доброе утро! Куда отправимся?"
        case 12..<18: return "Добрый день! Куда отправимся?"
        case 18..<23: return "Добрый вечер! Куда отправимся?"
        default: return "Доброй ночи! Куда отправимся?"
        }
    }
}
