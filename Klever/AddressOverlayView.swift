import SwiftUI

struct AddressSuggestion: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let url: String
    let icon: String
}

struct AddressOverlayView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @Binding var screen: KleverScreen?
    @State private var text: String = ""
    @StateObject private var speech = SpeechRecognizer()
    @StateObject private var suggester = SuggestService()
    @FocusState private var focused: Bool

    private var glass: LiquidGlassStyle {
        LiquidGlassStyle(
            enabled: engine.settings.liquidGlassEnabled,
            intensity: engine.settings.liquidGlassIntensity,
            glow: engine.settings.liquidGlassGlow,
            theme: theme
        )
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var currentSuggestions: [AddressSuggestion] {
        let q = trimmed.lowercased()
        var result: [AddressSuggestion] = []
        var seen = Set<String>()

        if q.isEmpty {
            for bookmark in engine.bookmarks {
                if seen.insert(bookmark.url).inserted {
                    result.append(
                        AddressSuggestion(
                            title: bookmark.displayTitle,
                            subtitle: bookmark.host,
                            url: bookmark.url,
                            icon: "star.fill"
                        )
                    )
                }
            }
        } else {
            for bookmark in engine.bookmarks where bookmark.title.lowercased().contains(q) || bookmark.url.lowercased().contains(q) {
                if seen.insert(bookmark.url).inserted {
                    result.append(
                        AddressSuggestion(
                            title: bookmark.displayTitle,
                            subtitle: bookmark.host,
                            url: bookmark.url,
                            icon: "star.fill"
                        )
                    )
                }
            }
        }

        for entry in engine.history where q.isEmpty || entry.title.lowercased().contains(q) || entry.url.lowercased().contains(q) {
            if seen.insert(entry.url).inserted {
                result.append(
                    AddressSuggestion(
                        title: entry.displayTitle,
                        subtitle: entry.host,
                        url: entry.url,
                        icon: "clock.fill"
                    )
                )
            }
        }

        return Array(result.prefix(q.isEmpty ? 6 : 8))
    }

    var body: some View {
        let tab = engine.activeTab
        ZStack {
            theme.background.ignoresSafeArea()
            LinearGradient(
                colors: [theme.background, theme.background, theme.accent2.opacity(0.12)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar(tab: tab)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        if trimmed.isEmpty {
                            bookmarkActionRow(tab: tab)
                            shareActionRow(tab: tab)
                            startPageActionRow(tab: tab)
                            findOnPageActionRow(tab: tab)
                            zoomRow()
                        } else {
                            searchRow(tab: tab)
                        }

                        if !currentSuggestions.isEmpty {
                            sectionTitle(trimmed.isEmpty ? "Закладки и история" : "Подсказки")
                            suggestionList(currentSuggestions, tab: tab)
                        }

                        if !trimmed.isEmpty && !suggester.suggestions.isEmpty {
                            sectionTitle("Поисковые подсказки")
                            VStack(spacing: 6) {
                                ForEach(Array(suggester.suggestions.prefix(7)), id: \.self) { item in
                                    Button {
                                        openRemoteSuggestion(item, tab: tab)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: "magnifyingglass")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(theme.dim)
                                                .frame(width: 34, height: 34)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                        .fill(theme.accent.opacity(0.10))
                                                )
                                            Text(item)
                                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                                .foregroundColor(theme.text)
                                                .lineLimit(1)
                                            Spacer(minLength: 0)
                                            Image(systemName: "arrow.up.left")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(theme.dim)
                                        }
                                        .padding(.horizontal, 12)
                                        .frame(height: 50)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(theme.card.opacity(0.8))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }

                quickActions
            }
        }
        .onAppear {
            if text.isEmpty, let tab = tab, !tab.urlString.isEmpty {
                text = tab.urlString
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                focused = true
            }
        }
        .onChange(of: text) { value in
            suggester.fetch(query: value, engine: engine.settings.searchEngine)
        }
        .onChange(of: speech.transcript) { value in
            if speech.isRecording {
                text = value
            }
        }
        .onDisappear {
            speech.stop()
            suggester.clear()
        }
    }

    private func topBar(tab: BrowserTab?) -> some View {
        HStack(spacing: 10) {
            Button("Отмена") {
                close()
            }
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundColor(theme.dim)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.dim)
                TextField("Поиск или адрес", text: $text)
                    .focused($focused)
                    .keyboardType(.webSearch)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .submitLabel(.go)
                    .onSubmit { submit(tab: tab) }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(theme.text)
                    .tint(theme.accent)
                Button {
                    if speech.isRecording {
                        speech.stop()
                    } else {
                        text = ""
                        speech.transcript = ""
                        speech.start()
                    }
                } label: {
                    Image(systemName: speech.isRecording ? "mic.fill" : "mic")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(speech.isRecording ? Color(hex: 0xFF6B6B) : theme.dim)
                }
                .buttonStyle(.plain)
                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(theme.dim)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.accent.opacity(0.4), lineWidth: 1)
                    )
            )

            Button {
                submit(tab: tab)
            } label: {
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 30))
                    .foregroundColor(theme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private func searchRow(tab: BrowserTab?) -> some View {
        Button {
            submit(tab: tab)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.ink)
                    .frame(width: 34, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(theme.accent)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Искать: \(trimmed)")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                        .lineLimit(1)
                    Text("Поиск в \(engine.settings.searchEngine.title)")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.left")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(theme.dim)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.accent.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.accent.opacity(0.35), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func bookmarkActionRow(tab: BrowserTab?) -> some View {
        if let tab = tab, !tab.urlString.isEmpty {
            Button {
                engine.toggleBookmark(url: tab.urlString, title: tab.title)
            } label: {
                actionRow(
                    icon: engine.isBookmarked(tab.urlString) ? "star.fill" : "star",
                    title: engine.isBookmarked(tab.urlString) ? "Убрать из закладок" : "Добавить в закладки",
                    subtitle: tab.displayTitle
                )
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func shareActionRow(tab: BrowserTab?) -> some View {
        if let tab = tab, !tab.urlString.isEmpty, let url = URL(string: tab.urlString) {
            ShareLink(item: url) {
                actionRow(icon: "square.and.arrow.up", title: "Поделиться страницей", subtitle: tab.host)
            }
            .buttonStyle(.plain)
        }
    }

    private func startPageActionRow(tab: BrowserTab?) -> some View {
        Group {
            if let tab = tab, !tab.urlString.isEmpty {
                Button {
                    engine.showStartPage()
                    close()
                } label: {
                    actionRow(icon: "house.fill", title: "Стартовая страница", subtitle: "Клевер")
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func findOnPageActionRow(tab: BrowserTab?) -> some View {
        if let tab = tab, !tab.urlString.isEmpty {
            Button {
                close()
                engine.showFindBar()
            } label: {
                actionRow(icon: "doc.text.magnifyingglass", title: "Найти на странице", subtitle: tab.host)
            }
            .buttonStyle(.plain)
        }
    }

    private func actionRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(theme.accent.opacity(0.14))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(theme.dim.opacity(0.6))
        }
        .padding(.horizontal, 12)
        .frame(height: 58)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(theme.dim)
            .kerning(1.1)
            .padding(.top, 6)
            .padding(.leading, 4)
    }

    private func suggestionList(_ items: [AddressSuggestion], tab: BrowserTab?) -> some View {
        VStack(spacing: 8) {
            ForEach(items) { item in
                Button {
                    open(url: item.url, tab: tab)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.accent)
                            .frame(width: 34, height: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(theme.accent.opacity(0.14))
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(theme.text)
                                .lineLimit(1)
                            Text(item.subtitle)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(theme.dim)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.left")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(theme.dim)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 56)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var quickActions: some View {
        HStack(spacing: 8) {
            quickAction(icon: "plus", title: "Новая") {
                engine.newTab()
                close()
            }
            quickAction(icon: "square.on.square", title: "Вкладки") {
                screen = .tabs
            }
            quickAction(icon: "clock.arrow.circlepath", title: "Библиотека") {
                screen = .library
            }
            quickAction(icon: "gearshape", title: "Настройки") {
                screen = .settings
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(
            theme.background.opacity(0.96)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(theme.accent.opacity(0.12))
                        .frame(height: 1)
                }
        )
    }

    private func quickAction(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 44, height: 36)
                    .kleverGlass(glass, cornerRadius: 11)
                Text(title)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func zoomRow() -> some View {
        HStack(spacing: 10) {
            Image(systemName: "textformat.size")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(theme.accent.opacity(0.14))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text("Масштаб страницы")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("\(Int((engine.settings.pageZoom * 100).rounded()))%")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
            }
            Spacer(minLength: 0)
            Button {
                engine.changePageZoom(by: -0.1)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(theme.accent)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Button {
                engine.changePageZoom(by: 0.1)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(theme.accent)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Button {
                engine.resetPageZoom()
            } label: {
                Text("100%")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(theme.dim)
                    .frame(width: 44, height: 32)
                    .background(Capsule().fill(theme.card))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 58)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
    }

    private func openRemoteSuggestion(_ suggestion: String, tab: BrowserTab?) {
        guard let tab = tab else { return }
        engine.navigate(tabID: tab.id, to: suggestion)
        focused = false
        close()
    }

    private func submit(tab: BrowserTab?) {
        let value = trimmed
        guard !value.isEmpty, let tab = tab else { return }
        engine.navigate(tabID: tab.id, to: value)
        focused = false
        close()
    }

    private func open(url: String, tab: BrowserTab?) {
        guard let tab = tab else { return }
        engine.navigate(tabID: tab.id, to: url)
        focused = false
        close()
    }

    private func close() {
        screen = nil
    }
}
