import Foundation
import WebKit
import UIKit
import Combine

struct BackHistoryEntry: Identifiable {
    let id = UUID()
    let title: String
    let url: String
    fileprivate let item: WKBackForwardListItem
}

final class BrowserEngine: NSObject, ObservableObject {
    @Published var tabs: [BrowserTab] = []
    @Published var activeTabID: UUID = UUID()
    @Published var history: [HistoryEntry] = []
    @Published var bookmarks: [Bookmark] = []
    @Published var downloads: [DownloadItem] = []
    @Published var settings: KleverSettings = KleverSettings()

    static let desktopUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    private var webViews: [UUID: WKWebView] = [:]
    private var observations: [UUID: [NSKeyValueObservation]] = [:]
    private var downloadDestinations: [ObjectIdentifier: URL] = [:]
    private var downloadSources: [ObjectIdentifier: String] = [:]
    private var tabLastActive: [UUID: Date] = [:]
    private var lastContentOffset: [UUID: CGFloat] = [:]
    private var sleepTimer: Timer?
    private let stateURL: URL
    private let downloadsDir: URL
    private let privateStore = WKWebsiteDataStore.nonPersistent()

    @Published var dockCollapsed = false
    @Published var recentlyClosed: [ClosedTab] = []
    @Published var isFindBarVisible = false
    @Published var findStatus = ""

    var activeTab: BrowserTab? {
        tabs.first(where: { $0.id == activeTabID }) ?? tabs.first
    }

    override init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        stateURL = docs.appendingPathComponent("klever-state.json")
        downloadsDir = docs.appendingPathComponent("Downloads", isDirectory: true)
        super.init()
        try? FileManager.default.createDirectory(at: downloadsDir, withIntermediateDirectories: true)
        loadState()
        OrientationController.desktop = settings.desktopLayout
        if tabs.isEmpty {
            let tab = BrowserTab()
            tabs = [tab]
            activeTabID = tab.id
        }
        let now = Date()
        for tab in tabs {
            tabLastActive[tab.id] = now
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
        sleepTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.sleepInactiveTabsIfNeeded()
        }
    }

    // MARK: - Persistence

    private func loadState() {
        guard let data = try? Data(contentsOf: stateURL),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else { return }
        var restoredTabs = state.tabs
        for index in restoredTabs.indices {
            restoredTabs[index].isLoading = false
            restoredTabs[index].progress = 0
            restoredTabs[index].canGoBack = false
            restoredTabs[index].canGoForward = false
        }
        restoredTabs.removeAll(where: { $0.isPrivate })
        tabs = restoredTabs
        if let id = state.activeTabID, restoredTabs.contains(where: { $0.id == id }) {
            activeTabID = id
        } else if let first = restoredTabs.first {
            activeTabID = first.id
        }
        history = state.history
        bookmarks = state.bookmarks
        downloads = state.downloads
        settings = state.settings
    }

    func persist() {
        let storedTabs = tabs.filter { !$0.isPrivate }
        let storedActiveID: UUID? = storedTabs.contains(where: { $0.id == activeTabID }) ? activeTabID : storedTabs.first?.id
        let state = PersistedState(
            tabs: storedTabs,
            activeTabID: storedActiveID,
            history: history,
            bookmarks: bookmarks,
            downloads: downloads,
            settings: settings
        )
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: stateURL, options: .atomic)
    }

    // MARK: - Tabs

    @discardableResult
    func newTab(url: String? = nil, activate: Bool = true, isPrivate: Bool = false) -> UUID {
        var tab = BrowserTab(urlString: url ?? "")
        tab.isPrivate = isPrivate
        tabs.append(tab)
        tabLastActive[tab.id] = Date()
        if activate {
            activeTabID = tab.id
            dockCollapsed = false
        }
        persist()
        return tab.id
    }

    func selectTab(_ id: UUID) {
        guard tabs.contains(where: { $0.id == id }) else { return }
        if let old = activeTab?.id {
            tabLastActive[old] = Date()
        }
        activeTabID = id
        tabLastActive[id] = Date()
        dockCollapsed = false
        persist()
    }

    func closeTab(_ id: UUID) {
        observations[id]?.forEach { $0.invalidate() }
        observations.removeValue(forKey: id)
        if let webView = webViews[id] {
            webView.stopLoading()
            webView.navigationDelegate = nil
            webView.uiDelegate = nil
            webView.removeFromSuperview()
        }
        webViews.removeValue(forKey: id)
        tabLastActive.removeValue(forKey: id)
        lastContentOffset.removeValue(forKey: id)
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        let closing = tabs[index]
        if !closing.urlString.isEmpty {
            recentlyClosed.removeAll(where: { $0.url == closing.urlString })
            recentlyClosed.insert(
                ClosedTab(title: closing.displayTitle, url: closing.urlString, isPrivate: closing.isPrivate),
                at: 0
            )
            if recentlyClosed.count > 12 {
                recentlyClosed.removeLast(recentlyClosed.count - 12)
            }
        }
        tabs.remove(at: index)
        if tabs.isEmpty {
            let tab = BrowserTab()
            tabs = [tab]
            activeTabID = tab.id
        } else if activeTabID == id {
            let nextIndex = min(index, tabs.count - 1)
            activeTabID = tabs[nextIndex].id
        }
        persist()
    }

    func closeAllTabs() {
        for (_, webView) in webViews {
            webView.stopLoading()
            webView.navigationDelegate = nil
            webView.uiDelegate = nil
            webView.removeFromSuperview()
        }
        for (_, list) in observations { list.forEach { $0.invalidate() } }
        webViews.removeAll()
        observations.removeAll()
        tabLastActive.removeAll()
        let tab = BrowserTab()
        tabs = [tab]
        activeTabID = tab.id
        tabLastActive[tab.id] = Date()
        persist()
    }

    func closePrivateTabs() {
        let ids = tabs.filter { $0.isPrivate }.map { $0.id }
        for id in ids {
            closeTab(id)
        }
    }

    func reopenClosedTab(_ entry: ClosedTab) {
        recentlyClosed.removeAll(where: { $0.id == entry.id })
        newTab(url: entry.url, activate: true, isPrivate: entry.isPrivate)
    }

    func selectAdjacentTab(offset: Int) {
        guard tabs.count > 1, let index = tabs.firstIndex(where: { $0.id == activeTabID }) else { return }
        let next = ((index + offset) % tabs.count + tabs.count) % tabs.count
        selectTab(tabs[next].id)
    }

    // MARK: - Navigation

    func resolveURL(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        let explicitSchemes = ["http://", "https://", "about:", "data:", "file:", "blob:"]
        if explicitSchemes.contains(where: { lower.hasPrefix($0) }) {
            return URL(string: text)
        }
        if lower.hasPrefix("localhost") || lower.hasPrefix("127.0.0.1") {
            return URL(string: "http://\(text)")
        }
        if looksLikeDomain(text) {
            return URL(string: "https://\(text)")
        }
        return settings.searchEngine.searchURL(for: text)
    }

    private func looksLikeDomain(_ text: String) -> Bool {
        guard !text.contains(" ") else { return false }
        let hostPart = text.split(whereSeparator: { $0 == "/" || $0 == "?" || $0 == "#" }).first.map(String.init) ?? text
        guard !hostPart.isEmpty, !hostPart.contains(":") else { return false }
        let parts = hostPart.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2, let tld = parts.last, tld.count >= 2 else { return false }
        let tldOK = tld.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
        let hostOK = parts.dropLast().allSatisfy { part in
            !part.isEmpty && part.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
        }
        return tldOK && hostOK
    }

    func navigate(tabID: UUID, to input: String) {
        guard let url = resolveURL(input) else { return }
        dockCollapsed = false
        updateTab(tabID) { tab in
            tab.urlString = url.absoluteString
            tab.title = ""
            tab.isLoading = true
            tab.progress = 0.05
            tab.canGoBack = false
            tab.canGoForward = false
        }
        if let webView = webViews[tabID] {
            webView.load(URLRequest(url: url))
        }
        persist()
    }

    func goBack() {
        guard let id = activeTab?.id, let webView = webViews[id], webView.canGoBack else { return }
        webView.goBack()
    }

    func goForward() {
        guard let id = activeTab?.id, let webView = webViews[id], webView.canGoForward else { return }
        webView.goForward()
    }

    func reload() {
        guard let tab = activeTab, !tab.urlString.isEmpty, let webView = webViews[tab.id] else { return }
        if webView.isLoading {
            webView.stopLoading()
            updateTab(tab.id) { $0.isLoading = false }
        } else {
            webView.reload()
        }
    }

    func showFindBar() {
        isFindBarVisible = true
        findStatus = ""
    }

    func hideFindBar() {
        isFindBarVisible = false
        findStatus = ""
        if let id = activeTab?.id, let webView = webViews[id] {
            webView.find("", configuration: WKFindConfiguration()) { _ in }
        }
    }

    func findOnPage(_ text: String, backwards: Bool) {
        guard let id = activeTab?.id, let webView = webViews[id] else { return }
        if text.isEmpty {
            findStatus = ""
            webView.find("", configuration: WKFindConfiguration()) { _ in }
            return
        }
        let configuration = WKFindConfiguration()
        configuration.backwards = backwards
        configuration.caseSensitive = false
        configuration.wraps = true
        webView.find(text, configuration: configuration) { [weak self] result in
            DispatchQueue.main.async {
                self?.findStatus = result.matchFound ? "Найдено" : "Не найдено"
            }
        }
    }

    func backHistoryEntries() -> [BackHistoryEntry] {
        guard let id = activeTab?.id, let webView = webViews[id] else { return [] }
        return webView.backForwardList.backList.reversed().map { item in
            BackHistoryEntry(
                title: item.title ?? "",
                url: item.url?.absoluteString ?? "",
                item: item
            )
        }
    }

    func goBack(to entry: BackHistoryEntry) {
        guard let id = activeTab?.id, let webView = webViews[id] else { return }
        _ = webView.go(to: entry.item)
    }

    func showStartPage() {
        guard let id = activeTab?.id else { return }
        dockCollapsed = false
        updateTab(id) { tab in
            tab.urlString = ""
            tab.title = ""
            tab.isLoading = false
            tab.progress = 0
            tab.canGoBack = false
            tab.canGoForward = false
        }
        if let webView = webViews[id] {
            webView.stopLoading()
            webView.load(URLRequest(url: URL(string: "about:blank")!))
        }
        persist()
    }

    // MARK: - Web views

    @objc private func handlePullToRefresh(_ sender: UIRefreshControl) {
        if let webView = webViews.first(where: { $0.value.scrollView.refreshControl === sender })?.value {
            webView.reload()
        } else {
            sender.endRefreshing()
        }
    }

    func webView(for id: UUID) -> WKWebView {
        if let existing = webViews[id] { return existing }

        let tab = tabs.first(where: { $0.id == id })
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = (tab?.isPrivate == true) ? privateStore : WKWebsiteDataStore.default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true

        let contentController = configuration.userContentController
        contentController.add(WeakScriptMessageHandler(target: self), name: "kleverAutofill")
        for script in makeUserScripts() {
            contentController.addUserScript(script)
        }

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl
        webView.backgroundColor = .white
        webView.isOpaque = true
        webView.overrideUserInterfaceStyle = settings.darkSites ? .dark : .light
        webView.customUserAgent = settings.desktopSite ? BrowserEngine.desktopUserAgent : nil
        webView.pageZoom = CGFloat(min(2.0, max(0.5, settings.pageZoom)))
        webViews[id] = webView
        observe(webView, id: id)

        if let tab = tab, !tab.urlString.isEmpty, let url = URL(string: tab.urlString) {
            webView.load(URLRequest(url: url))
        } else {
            webView.load(URLRequest(url: URL(string: "about:blank")!))
        }
        return webView
    }

    private func observe(_ webView: WKWebView, id: UUID) {
        var list: [NSKeyValueObservation] = []

        list.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            let value = view.estimatedProgress
            DispatchQueue.main.async {
                self?.updateTab(id) { $0.progress = value }
            }
        })
        list.append(webView.observe(\.title, options: [.new]) { [weak self] view, _ in
            let value = view.title ?? ""
            DispatchQueue.main.async {
                guard !value.isEmpty else { return }
                self?.updateTab(id) { $0.title = value }
            }
        })
        list.append(webView.observe(\.url, options: [.new]) { [weak self] view, _ in
            let value = view.url?.absoluteString ?? ""
            DispatchQueue.main.async {
                guard !value.isEmpty, value != "about:blank" else { return }
                self?.updateTab(id) { $0.urlString = value }
            }
        })
        list.append(webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
            let value = view.canGoBack
            DispatchQueue.main.async {
                self?.updateTab(id) { $0.canGoBack = value }
            }
        })
        list.append(webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
            let value = view.canGoForward
            DispatchQueue.main.async {
                self?.updateTab(id) { $0.canGoForward = value }
            }
        })
        list.append(webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
            let value = view.isLoading
            DispatchQueue.main.async {
                self?.updateTab(id) { $0.isLoading = value }
                if !value {
                    view.scrollView.refreshControl?.endRefreshing()
                }
            }
        })
        list.append(webView.scrollView.observe(\.contentOffset, options: [.new]) { [weak self] scrollView, _ in
            let y = scrollView.contentOffset.y
            DispatchQueue.main.async {
                guard let self = self, self.activeTabID == id else { return }
                let previous = self.lastContentOffset[id] ?? y
                self.lastContentOffset[id] = y
                let delta = y - previous
                if delta > 3, y > 24 {
                    if !self.dockCollapsed { self.dockCollapsed = true }
                } else if delta < -3 {
                    if self.dockCollapsed { self.dockCollapsed = false }
                }
            }
        })

        observations[id] = list
    }

    private func updateTab(_ id: UUID, _ block: (inout BrowserTab) -> Void) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        block(&tabs[index])
    }

    private func tabID(for webView: WKWebView) -> UUID? {
        webViews.first(where: { $0.value === webView })?.key
    }

    // MARK: - Settings

    func setTheme(_ theme: KleverTheme) {
        settings.theme = theme
        persist()
    }

    func setSearchEngine(_ searchEngine: SearchEngine) {
        settings.searchEngine = searchEngine
        persist()
    }

    func setDesktopSite(_ enabled: Bool) {
        settings.desktopSite = enabled
        applyUserAgent(enabled)
        persist()
    }

    func setDesktopLayout(_ enabled: Bool) {
        settings.desktopLayout = enabled
        settings.desktopSite = enabled
        applyUserAgent(enabled)
        OrientationController.update(desktop: enabled, rotate: true)
        persist()
    }

    private func applyUserAgent(_ desktop: Bool) {
        let userAgent = desktop ? BrowserEngine.desktopUserAgent : nil
        for webView in webViews.values { webView.customUserAgent = userAgent }
        if let tab = activeTab, !tab.urlString.isEmpty, let webView = webViews[tab.id] {
            webView.reload()
        }
    }

    func setDesktopScale(_ value: Double) {
        settings.desktopScale = min(1.0, max(0.5, value))
        persist()
    }

    func setBackground(_ style: BackgroundStyle) {
        settings.background = style
        persist()
    }

    func setDarkSites(_ enabled: Bool) {
        settings.darkSites = enabled
        let style: UIUserInterfaceStyle = enabled ? .dark : .light
        for webView in webViews.values { webView.overrideUserInterfaceStyle = style }
        if let tab = activeTab, !tab.urlString.isEmpty, let webView = webViews[tab.id] {
            webView.reload()
        }
        persist()
    }

    func setLiquidGlassEnabled(_ enabled: Bool) {
        settings.liquidGlassEnabled = enabled
        persist()
    }

    func setLiquidGlassIntensity(_ value: Double) {
        settings.liquidGlassIntensity = min(1.0, max(0.0, value))
        persist()
    }

    func setLiquidGlassGlow(_ value: Double) {
        settings.liquidGlassGlow = min(1.0, max(0.0, value))
        persist()
    }

    func saveCustomRule(_ rule: CustomCodeRule) {
        if let index = settings.customRules.firstIndex(where: { $0.id == rule.id }) {
            settings.customRules[index] = rule
        } else {
            settings.customRules.append(rule)
        }
        persist()
        refreshUserScripts()
    }

    func deleteCustomRule(_ id: UUID) {
        settings.customRules.removeAll(where: { $0.id == id })
        persist()
        refreshUserScripts()
    }

    func completeOnboarding(signingIn urlString: String? = nil) {
        settings.hasCompletedOnboarding = true
        if let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) {
            if let tab = activeTab, tab.urlString.isEmpty {
                navigate(tabID: tab.id, to: url.absoluteString)
            } else {
                newTab(url: url.absoluteString)
            }
        }
        persist()
    }

    func clearWebCache() {
        let types: Set<String> = [
            WKWebsiteDataTypeDiskCache,
            WKWebsiteDataTypeMemoryCache,
            WKWebsiteDataTypeOfflineWebApplicationCache,
            WKWebsiteDataTypeFetchCache,
            WKWebsiteDataTypeServiceWorkerRegistrations
        ]
        WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
            DispatchQueue.main.async {
                for (_, webView) in self.webViews {
                    webView.reload()
                }
            }
        }
    }

    // MARK: - Custom background, zoom, bookmarks bar

    private var customBackgroundURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("custom-background.img")
    }

    func setCustomBackgroundData(_ data: Data) -> Bool {
        guard UIImage(data: data) != nil else { return false }
        do {
            try data.write(to: customBackgroundURL, options: .atomic)
        } catch {
            return false
        }
        settings.customBackgroundFile = customBackgroundURL.lastPathComponent
        settings.background = .custom
        persist()
        return true
    }

    func setCustomBackgroundLink(_ link: String) {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        guard lower.hasPrefix("http://") || lower.hasPrefix("https://") else { return }
        settings.customBackgroundLink = trimmed
        settings.background = .custom
        persist()
    }

    func clearCustomBackground() {
        try? FileManager.default.removeItem(at: customBackgroundURL)
        settings.customBackgroundFile = ""
        settings.customBackgroundLink = ""
        if settings.background == .custom {
            settings.background = .gradient
        }
        persist()
    }

    func setPageZoom(_ value: Double) {
        settings.pageZoom = min(2.0, max(0.5, value))
        for webView in webViews.values {
            webView.pageZoom = CGFloat(settings.pageZoom)
        }
        persist()
    }

    func changePageZoom(by delta: Double) {
        let next = ((settings.pageZoom + delta) * 10).rounded() / 10
        setPageZoom(next)
    }

    func resetPageZoom() {
        setPageZoom(1.0)
    }

    func setBookmarksBar(_ enabled: Bool) {
        settings.bookmarksBar = enabled
        persist()
    }

    var showsBookmarksBar: Bool {
        settings.bookmarksBar && !bookmarks.isEmpty
    }

    func setOptimizationEnabled(_ enabled: Bool) {
        settings.optimizationEnabled = enabled
        persist()
    }

    func setSleepAfterSeconds(_ value: Double) {
        settings.sleepAfterSeconds = min(1800, max(30, value))
        persist()
    }

    func setSleepTabThreshold(_ value: Int) {
        settings.sleepTabThreshold = min(20, max(2, value))
        persist()
    }

    func setPlusPlan(_ plan: String) {
        settings.plusPlan = plan
        persist()
    }

    func addBookmark(url: String, title: String) {
        guard !url.isEmpty else { return }
        if let index = bookmarks.firstIndex(where: { $0.url == url }) {
            if !title.isEmpty { bookmarks[index].title = title }
        } else {
            bookmarks.insert(Bookmark(url: url, title: title.isEmpty ? url : title, date: Date()), at: 0)
        }
        persist()
    }

    func importPasswords(_ entries: [(site: String, login: String, password: String)]) {
        for entry in entries {
            let exists = PasswordStore.shared.items.contains(where: { $0.site == entry.site && $0.login == entry.login })
            if !exists {
                PasswordStore.shared.add(site: entry.site, login: entry.login, password: entry.password)
            }
        }
    }

    // MARK: - Tab optimization

    func sleepTab(_ id: UUID) {
        guard id != activeTabID else { return }
        observations[id]?.forEach { $0.invalidate() }
        observations.removeValue(forKey: id)
        if let webView = webViews[id] {
            webView.stopLoading()
            webView.navigationDelegate = nil
            webView.uiDelegate = nil
            webView.removeFromSuperview()
        }
        webViews.removeValue(forKey: id)
        updateTab(id) { tab in
            tab.isLoading = false
            tab.progress = 0
            tab.canGoBack = false
            tab.canGoForward = false
        }
    }

    func sleepInactiveTabs(force: Bool) {
        let now = Date()
        let threshold = settings.sleepTabThreshold
        let limit = tabs.count > threshold ? min(settings.sleepAfterSeconds, 60) : settings.sleepAfterSeconds
        for tab in tabs where tab.id != activeTabID {
            let idle = now.timeIntervalSince(tabLastActive[tab.id] ?? now)
            if force || (settings.optimizationEnabled && idle > limit) {
                sleepTab(tab.id)
            }
        }
    }

    private func sleepInactiveTabsIfNeeded() {
        guard settings.optimizationEnabled else { return }
        sleepInactiveTabs(force: false)
    }

    @objc private func handleMemoryWarning() {
        sleepInactiveTabs(force: true)
    }

    // MARK: - Custom CSS / JavaScript per site

    private func makeUserScripts() -> [WKUserScript] {
        var scripts: [WKUserScript] = []
        if let url = Bundle.main.url(forResource: "email-suggest", withExtension: "js"),
           let source = try? String(contentsOf: url, encoding: .utf8) {
            scripts.append(WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        if let url = Bundle.main.url(forResource: "autofill", withExtension: "js"),
           let source = try? String(contentsOf: url, encoding: .utf8) {
            scripts.append(WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        let activeRules = settings.customRules.filter { $0.enabled && $0.hasCode }
        guard !activeRules.isEmpty else { return scripts }
        let payload: [[String: String]] = activeRules.map {
            ["site": $0.site, "css": $0.css, "js": $0.js]
        }
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return [] }

        let cssSource = """
        (function(){
          var rules = \(json);
          var host = location.hostname.toLowerCase();
          function kleverMatch(site, host) {
            var list = String(site || '').trim().toLowerCase().split(/[,\\s]+/);
            for (var j = 0; j < list.length; j++) {
              var s = list[j];
              if (!s) continue;
              if (s === '*') return true;
              s = s.replace(/^https?:\\/\\//, '').split('/')[0];
              if (s.indexOf('*.') === 0) s = s.substring(2);
              if (host === s || host.slice(-(s.length + 1)) === '.' + s) return true;
            }
            return false;
          }
          var css = '';
          for (var i = 0; i < rules.length; i++) {
            if (kleverMatch(rules[i].site, host) && rules[i].css) { css += rules[i].css + '\\n'; }
          }
          if (!css) return;
          var style = document.createElement('style');
          style.id = 'klever-custom-css';
          style.textContent = css;
          (document.head || document.documentElement).appendChild(style);
        })();
        """

        let jsSource = """
        (function(){
          var rules = \(json);
          var host = location.hostname.toLowerCase();
          function kleverMatch(site, host) {
            var list = String(site || '').trim().toLowerCase().split(/[,\\s]+/);
            for (var j = 0; j < list.length; j++) {
              var s = list[j];
              if (!s) continue;
              if (s === '*') return true;
              s = s.replace(/^https?:\\/\\//, '').split('/')[0];
              if (s.indexOf('*.') === 0) s = s.substring(2);
              if (host === s || host.slice(-(s.length + 1)) === '.' + s) return true;
            }
            return false;
          }
          for (var i = 0; i < rules.length; i++) {
            if (kleverMatch(rules[i].site, host) && rules[i].js) {
              try { (new Function(rules[i].js))(); } catch (e) { console.log('Klever custom JS error:', e); }
            }
          }
        })();
        """

        scripts.append(WKUserScript(source: cssSource, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        scripts.append(WKUserScript(source: jsSource, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        return scripts
    }

    func refreshUserScripts() {
        let scripts = makeUserScripts()
        for (_, webView) in webViews {
            let controller = webView.configuration.userContentController
            controller.removeAllUserScripts()
            for script in scripts {
                controller.addUserScript(script)
            }
        }
        if let tab = activeTab, !tab.urlString.isEmpty, let webView = webViews[tab.id] {
            webView.reload()
        }
    }

    // MARK: - Bookmarks / history / downloads

    func isBookmarked(_ urlString: String) -> Bool {
        !urlString.isEmpty && bookmarks.contains(where: { $0.url == urlString })
    }

    func toggleBookmark(url: String, title: String) {
        guard !url.isEmpty else { return }
        if let index = bookmarks.firstIndex(where: { $0.url == url }) {
            bookmarks.remove(at: index)
        } else {
            bookmarks.insert(Bookmark(url: url, title: title.isEmpty ? url : title, date: Date()), at: 0)
        }
        persist()
    }

    func removeBookmark(_ id: UUID) {
        bookmarks.removeAll(where: { $0.id == id })
        persist()
    }

    func removeHistory(_ id: UUID) {
        history.removeAll(where: { $0.id == id })
        persist()
    }

    func clearHistory() {
        history.removeAll()
        persist()
    }

    func recordHistory(url: String, title: String) {
        history.removeAll(where: { $0.url == url })
        history.insert(HistoryEntry(url: url, title: title, date: Date()), at: 0)
        if history.count > 500 { history = Array(history.prefix(500)) }
        persist()
    }

    func removeDownload(_ item: DownloadItem) {
        try? FileManager.default.removeItem(atPath: item.path)
        downloads.removeAll(where: { $0.id == item.id })
        persist()
    }

    func resetContent() {
        clearHistory()
        bookmarks.removeAll()
        for item in downloads { try? FileManager.default.removeItem(atPath: item.path) }
        downloads.removeAll()
        closeAllTabs()
        persist()
    }

    private func sanitizeFilename(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "_")
        return cleaned.isEmpty ? "file" : cleaned
    }

    private func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
        var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scene?.windows.first?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }

    private func presentAlert(title: String, message: String, completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let controller = self.topViewController() else {
                completion()
                return
            }
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "ОК", style: .default) { _ in completion() })
            controller.present(alert, animated: true)
        }
    }

    private func presentConfirm(title: String, message: String, completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            guard let controller = self.topViewController() else {
                completion(false)
                return
            }
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completion(false) })
            alert.addAction(UIAlertAction(title: "ОК", style: .default) { _ in completion(true) })
            controller.present(alert, animated: true)
        }
    }
}

// MARK: - WKNavigationDelegate

extension BrowserEngine: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased(),
           !["http", "https", "about", "data", "blob", "file"].contains(scheme) {
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        let suggested = navigationResponse.response.suggestedFilename?.lowercased() ?? ""
        let pathExt = (navigationResponse.response.url?.pathExtension ?? "").lowercased()
        if !navigationResponse.canShowMIMEType || suggested.hasSuffix(".ipa") || pathExt == "ipa" {
            decisionHandler(.download)
        } else {
            decisionHandler(.allow)
        }
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard let id = tabID(for: webView) else { return }
        let urlString = webView.url?.absoluteString ?? ""
        updateTab(id) { tab in
            tab.isLoading = true
            if !urlString.isEmpty && urlString != "about:blank" { tab.urlString = urlString }
        }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        guard let id = tabID(for: webView) else { return }
        let urlString = webView.url?.absoluteString ?? ""
        if !urlString.isEmpty && urlString != "about:blank" {
            updateTab(id) { $0.urlString = urlString }
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let id = tabID(for: webView) else { return }
        let urlString = webView.url?.absoluteString ?? ""
        let pageTitle = webView.title ?? ""
        updateTab(id) { tab in
            tab.isLoading = false
            tab.progress = 1
            if !urlString.isEmpty && urlString != "about:blank" { tab.urlString = urlString }
            if !pageTitle.isEmpty { tab.title = pageTitle }
            tab.canGoBack = webView.canGoBack
            tab.canGoForward = webView.canGoForward
        }
        if let tab = tabs.first(where: { $0.id == id }),
           !tab.isPrivate,
           !urlString.isEmpty,
           urlString != "about:blank",
           let url = webView.url,
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            let finalTitle = pageTitle.isEmpty ? (url.host ?? urlString) : pageTitle
            recordHistory(url: urlString, title: finalTitle)
        }
        persist()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard let id = tabID(for: webView) else { return }
        updateTab(id) { $0.isLoading = false }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        guard let id = tabID(for: webView) else { return }
        updateTab(id) { tab in
            tab.isLoading = false
            tab.progress = 0
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - WKUIDelegate

extension BrowserEngine: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            let urlString = url.absoluteString
            if !urlString.isEmpty && urlString != "about:blank" {
                newTab(url: urlString, activate: true)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        presentAlert(title: webView.title ?? "Сообщение", message: message) {
            completionHandler()
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        presentConfirm(title: webView.title ?? "Подтверждение", message: message) { result in
            completionHandler(result)
        }
    }

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.prompt)
    }
}

// MARK: - WKDownloadDelegate

extension BrowserEngine: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let safeName = sanitizeFilename(suggestedFilename.isEmpty ? "file" : suggestedFilename)
        var destination = downloadsDir.appendingPathComponent(safeName)
        var counter = 1
        while FileManager.default.fileExists(atPath: destination.path) {
            let base = (safeName as NSString).deletingPathExtension
            let ext = (safeName as NSString).pathExtension
            let candidate = ext.isEmpty ? "\(base)-\(counter)" : "\(base)-\(counter).\(ext)"
            destination = downloadsDir.appendingPathComponent(candidate)
            counter += 1
        }
        downloadDestinations[ObjectIdentifier(download)] = destination
        let sourceURL = response.url?.absoluteString
        downloadSources[ObjectIdentifier(download)] = sourceURL
        DispatchQueue.main.async {
            self.downloads.insert(
                DownloadItem(filename: destination.lastPathComponent, path: destination.path, date: Date(), size: 0, sourceURL: sourceURL),
                at: 0
            )
            self.persist()
        }
        completionHandler(destination)
    }

    func downloadDidFinish(_ download: WKDownload) {
        let key = ObjectIdentifier(download)
        guard let destination = downloadDestinations[key] else { return }
        let attributes = try? FileManager.default.attributesOfItem(atPath: destination.path)
        let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
        DispatchQueue.main.async {
            if let index = self.downloads.firstIndex(where: { $0.path == destination.path }) {
                self.downloads[index].size = size
            }
            self.persist()
        }
        downloadDestinations.removeValue(forKey: key)
        downloadSources.removeValue(forKey: key)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        let key = ObjectIdentifier(download)
        if let destination = downloadDestinations[key] {
            DispatchQueue.main.async {
                self.downloads.removeAll(where: { $0.path == destination.path })
                self.persist()
            }
        }
        downloadDestinations.removeValue(forKey: key)
        downloadSources.removeValue(forKey: key)
    }
}

// MARK: - Password autofill (Keychain -> page)

final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?

    init(target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

extension BrowserEngine: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "kleverAutofill",
              let body = message.body as? [String: Any],
              let host = body["host"] as? String,
              let item = passwordMatch(for: host),
              let webView = message.webView else { return }
        let login = BrowserEngine.jsString(item.login)
        let password = BrowserEngine.jsString(item.password)
        let js = "window.__kleverFillPassword(\(login), \(password));"
        DispatchQueue.main.async {
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func passwordMatch(for host: String) -> SavedPassword? {
        let h = host.lowercased().replacingOccurrences(of: "www.", with: "")
        return PasswordStore.shared.items.first(where: { item in
            let site = item.displaySite.lowercased().replacingOccurrences(of: "www.", with: "")
            if site.isEmpty { return false }
            return h == site || h.hasSuffix("." + site) || site.hasSuffix("." + h)
        })
    }

    static func jsString(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value]),
              let json = String(data: data, encoding: .utf8),
              json.hasPrefix("["), json.hasSuffix("]") else {
            return "\"\""
        }
        return String(json.dropFirst().dropLast())
    }
}
