import SwiftUI

struct StartPageView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    let onOpenTabs: () -> Void
    let onOpenSettings: () -> Void

    @State private var query: String = ""
    @StateObject private var speech = SpeechRecognizer()
    @FocusState private var searchFocused: Bool

    private var recentHistory: [HistoryEntry] {
        Array(engine.history.prefix(4))
    }

    var body: some View {
        ZStack {
            KleverBackgroundView(theme: theme)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    TimelineView(.periodic(from: .now, by: 30)) { context in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(KleverClock.dateText(context.date))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(theme.dim)
                            Text(KleverClock.greeting(context.date))
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(theme.text)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    searchBar
                    Button {
                        openAIMode()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Режим ИИ")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                            Text("Google AI Mode")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(theme.dim)
                        }
                        .foregroundColor(theme.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(
                            Capsule()
                                .fill(theme.accent.opacity(0.12))
                                .overlay(Capsule().stroke(theme.accent.opacity(0.3), lineWidth: 1))
                        )
                    }
                    .buttonStyle(.plain)
                    quickLinks
                    if !recentHistory.isEmpty {
                        recentSection
                    }
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 28)
            }
        }
        .onChange(of: speech.transcript) { value in
            if speech.isRecording {
                query = value
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 50, height: 50)
                .shadow(color: Color(hex: 0x3CE39A).opacity(0.25), radius: 10, x: 0, y: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text("Клевер")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("браузер для iPhone")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
            }
            Spacer()
            Button(action: onOpenTabs) {
                Image(systemName: "square.on.square")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.text)
                    .frame(width: 40, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(theme.card.opacity(0.9))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(theme.accent.opacity(0.2), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.text)
                    .frame(width: 40, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(theme.card.opacity(0.9))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(theme.accent.opacity(0.2), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(theme.accent)
            TextField("Поиск или адрес", text: $query)
                .focused($searchFocused)
                .keyboardType(.webSearch)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.go)
                .onSubmit { submit() }
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundColor(theme.text)
                .tint(theme.accent)
            Button {
                if speech.isRecording {
                    speech.stop()
                } else {
                    query = ""
                    speech.transcript = ""
                    speech.start()
                }
            } label: {
                Image(systemName: speech.isRecording ? "mic.fill" : "mic")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(speech.isRecording ? Color(hex: 0xFF6B6B) : theme.dim)
            }
            .buttonStyle(.plain)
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
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(theme.card.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(theme.accent.opacity(0.4), lineWidth: 1)
                )
        )
    }

    private var quickLinks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("БЫСТРЫЕ ССЫЛКИ")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 16) {
                ForEach(QuickLink.defaults) { link in
                    Button {
                        open(url: link.url)
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                    .fill(theme.card.opacity(0.92))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                                            .stroke(theme.accent.opacity(0.16), lineWidth: 1)
                                    )
                                    .frame(width: 58, height: 58)
                                Image(link.icon)
                                    .resizable()
                                    .interpolation(.high)
                                    .scaledToFit()
                                    .frame(width: 38, height: 38)
                            }
                            Text(link.title)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(theme.text)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("НЕДАВНИЕ")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.2)
            VStack(spacing: 0) {
                ForEach(recentHistory) { entry in
                    Button {
                        open(url: entry.url)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(theme.accent)
                                .frame(width: 32, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(theme.accent.opacity(0.14))
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.displayTitle)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(theme.text)
                                    .lineLimit(1)
                                Text(entry.host)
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
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                        .background(theme.accent.opacity(0.1))
                        .padding(.leading, 56)
                }
            }
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.85)))
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("Клевер для iPhone • версия 1.0.0 beta")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(theme.dim)
            Text("Оригинальный Клевер создан swagraver-max")
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundColor(theme.dim.opacity(0.75))
            Link(destination: URL(string: "https://www.donationalerts.com/r/artemkaboost")!) {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                    Text("Поддержать проект · Donation Alerts · Артёмка Буст")
                }
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(theme.accent)
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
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
