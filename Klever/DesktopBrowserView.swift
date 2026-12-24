import SwiftUI

struct DesktopBrowserView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    let onOpenAddress: () -> Void

    private var glass: LiquidGlassStyle {
        LiquidGlassStyle(
            enabled: engine.settings.liquidGlassEnabled,
            intensity: engine.settings.liquidGlassIntensity,
            glow: engine.settings.liquidGlassGlow,
            theme: theme
        )
    }

    private var uiScale: CGFloat {
        CGFloat(min(1.0, max(0.5, engine.settings.desktopScale)))
    }

    var body: some View {
        GeometryReader { geo in
            if let tab = engine.activeTab {
                VStack(spacing: 0) {
                    tabStrip
                    toolbar(tab: tab)
                    if engine.showsBookmarksBar {
                        BookmarksBarView(theme: theme)
                            .background(theme.background.opacity(0.9))
                    }
                    ZStack {
                        WebContainerView(engine: engine, tabID: tab.id)
                            .opacity(tab.urlString.isEmpty ? 0 : 1)
                            .allowsHitTesting(!tab.urlString.isEmpty)

                        if tab.urlString.isEmpty {
                            DesktopStartPageView(theme: theme)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .top) {
                        if tab.isLoading && !tab.urlString.isEmpty {
                            ProgressView(value: max(0.02, min(1, tab.progress)))
                                .progressViewStyle(.linear)
                                .tint(theme.accent)
                                .frame(height: 2)
                        }
                    }
                }
                .frame(width: geo.size.width / uiScale, height: geo.size.height / uiScale, alignment: .topLeading)
                .scaleEffect(uiScale, anchor: .topLeading)
            }
        }
    }

    private var tabStrip: some View {
        HStack(spacing: 6) {
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 20, height: 20)
                .padding(.leading, 6)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(engine.tabs) { tab in
                        tabChip(tab)
                    }
                }
                .padding(.vertical, 4)
            }

            Button {
                engine.newTab()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(theme.accent)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 6)
        }
        .frame(height: 36)
        .background(theme.background.opacity(0.96))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.accent.opacity(0.14))
                .frame(height: 1)
        }
    }

    private func tabChip(_ tab: BrowserTab) -> some View {
        let isActive = tab.id == engine.activeTabID
        return HStack(spacing: 2) {
            Button {
                engine.selectTab(tab.id)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: tab.urlString.isEmpty ? "house.fill" : "globe")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(isActive ? theme.accent : theme.dim)
                    Text(tab.displayTitle)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(isActive ? theme.text : theme.dim)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .padding(.leading, 10)
                .frame(height: 28)
                .frame(minWidth: 84, maxWidth: 170, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                engine.closeTab(tab.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(theme.dim)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)
        }
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isActive ? theme.card : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(isActive ? theme.accent.opacity(0.4) : Color.clear, lineWidth: 1)
                )
        )
    }

    private func toolbar(tab: BrowserTab) -> some View {
        HStack(spacing: 6) {
            toolbarButton(systemName: "chevron.left", enabled: tab.canGoBack && !tab.urlString.isEmpty) {
                engine.goBack()
            }
            toolbarButton(systemName: "chevron.right", enabled: tab.canGoForward && !tab.urlString.isEmpty) {
                engine.goForward()
            }
            toolbarButton(systemName: reloadIcon(tab: tab), enabled: !tab.urlString.isEmpty) {
                engine.reload()
            }

            Button(action: onOpenAddress) {
                HStack(spacing: 8) {
                    Image(systemName: tab.urlString.isEmpty ? "magnifyingglass" : "lock.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(tab.urlString.isEmpty ? theme.dim : theme.accent)
                    Text(addressText(tab: tab))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(tab.urlString.isEmpty ? theme.dim : theme.text)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(height: 34)
                .kleverGlass(glass, cornerRadius: 10)
            }
            .buttonStyle(.plain)

            Button {
                engine.toggleBookmark(url: tab.urlString, title: tab.title)
            } label: {
                Image(systemName: engine.isBookmarked(tab.urlString) ? "star.fill" : "star")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(
                        tab.urlString.isEmpty
                            ? theme.dim.opacity(0.4)
                            : (engine.isBookmarked(tab.urlString) ? theme.accent : theme.text)
                    )
                    .frame(width: 34, height: 34)
                    .kleverGlass(glass, cornerRadius: 10)
            }
            .buttonStyle(.plain)
            .disabled(tab.urlString.isEmpty)

            Button {
                engine.setDesktopLayout(false)
            } label: {
                Text("(Телефон)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(theme.accent)
                    .padding(.horizontal, 10)
                    .frame(height: 34)
                    .kleverGlass(glass, cornerRadius: 10)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(theme.card.opacity(0.55))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.accent.opacity(0.10))
                .frame(height: 1)
        }
    }

    private func toolbarButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(enabled ? theme.text : theme.dim.opacity(0.35))
                .frame(width: 32, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func addressText(tab: BrowserTab) -> String {
        if tab.urlString.isEmpty { return "Поиск или адрес" }
        let text = tab.urlString
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        return text.isEmpty ? tab.urlString : text
    }

    private func reloadIcon(tab: BrowserTab) -> String {
        tab.isLoading ? "xmark" : "arrow.clockwise"
    }
}

struct DesktopStartPageView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @State private var query: String = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack {
            KleverBackgroundView(theme: theme)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    topRow
                    hero
                    quickLinks
                    if !engine.history.isEmpty {
                        recentRow
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 14)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var topRow: some View {
        HStack(spacing: 8) {
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 24, height: 24)
            Text("Клевер")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("(ПК)")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(theme.accent)
                .padding(.horizontal, 8)
                .frame(height: 20)
                .background(Capsule().fill(theme.accent.opacity(0.14)))
            Spacer()
            TimelineView(.periodic(from: .now, by: 30)) { context in
                Text(KleverClock.dateText(context.date))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
            }
        }
        .frame(maxWidth: 760)
    }

    private var hero: some View {
        VStack(spacing: 10) {
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 44, height: 44)
                .shadow(color: Color(hex: 0x3CE39A).opacity(0.28), radius: 10, x: 0, y: 4)
            searchBar
            Button {
                openAIMode()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Режим ИИ")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .foregroundColor(theme.accent)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(
                    Capsule()
                        .fill(theme.accent.opacity(0.12))
                        .overlay(Capsule().stroke(theme.accent.opacity(0.3), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: 640)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.accent)
            TextField("Поиск или адрес", text: $query)
                .focused($searchFocused)
                .keyboardType(.webSearch)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.go)
                .onSubmit { submit() }
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(theme.text)
                .tint(theme.accent)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(theme.dim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(theme.card.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(theme.accent.opacity(0.4), lineWidth: 1)
                )
        )
    }

    private var quickLinks: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 10) {
            ForEach(QuickLink.defaults) { link in
                Button {
                    open(url: link.url)
                } label: {
                    VStack(spacing: 5) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(theme.card.opacity(0.92))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(theme.accent.opacity(0.16), lineWidth: 1)
                                )
                                .frame(width: 46, height: 46)
                            Image(link.icon)
                                .resizable()
                                .interpolation(.high)
                                .scaledToFit()
                                .frame(width: 30, height: 30)
                        }
                        Text(link.title)
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 760)
    }

    private var recentRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("НЕДАВНИЕ")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(engine.history.prefix(10))) { entry in
                        Button {
                            open(url: entry.url)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundColor(theme.accent)
                                Text(entry.displayTitle)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(theme.text)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(
                                Capsule()
                                    .fill(theme.card.opacity(0.9))
                                    .overlay(
                                        Capsule()
                                            .stroke(theme.accent.opacity(0.16), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: 760, alignment: .leading)
    }

    private func submit() {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let tab = engine.activeTab else { return }
        engine.navigate(tabID: tab.id, to: text)
        query = ""
        searchFocused = false
    }

    private func open(url: String) {
        guard let tab = engine.activeTab else { return }
        searchFocused = false
        engine.navigate(tabID: tab.id, to: url)
    }

    private func openAIMode() {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let target: String
        if !value.isEmpty && value.contains(".") && !value.contains(" ") {
            target = value.lowercased().hasPrefix("http") ? value : "https://" + value
        } else {
            let base = "https://www.google.com/search?udm=50&aep=11&hl=ru"
            if value.isEmpty {
                target = base
            } else if let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                target = base + "&q=" + encoded
            } else {
                target = base
            }
        }
        guard let tab = engine.activeTab else { return }
        engine.navigate(tabID: tab.id, to: target)
        query = ""
        searchFocused = false
    }
}
