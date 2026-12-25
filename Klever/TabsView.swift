import SwiftUI

struct TabsView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @Binding var screen: KleverScreen?

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            LinearGradient(
                colors: [theme.background, theme.background, theme.accent2.opacity(0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(engine.tabs) { tab in
                                tabCard(tab)
                            }
                            addCard
                        }
                        if !engine.recentlyClosed.isEmpty {
                            recentlyClosedSection
                        }
                        if engine.tabs.contains(where: { $0.isPrivate }) {
                            Button {
                                engine.closePrivateTabs()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "eye.slash.fill")
                                    Text("Закрыть приватные вкладки")
                                }
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(hex: 0xFF8D7A))
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(Color(hex: 0xFF8D7A).opacity(0.12))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Вкладки")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("\(engine.tabs.count) открыто")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
            }
            Spacer()
            Button {
                engine.newTab(isPrivate: true)
                screen = nil
            } label: {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)

            Button {
                engine.newTab()
                screen = nil
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(theme.ink)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(theme.accent))
            }
            .buttonStyle(.plain)

            Button("Готово") {
                screen = nil
            }
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundColor(theme.accent)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(
                Capsule()
                    .fill(theme.accent.opacity(0.14))
                    .overlay(Capsule().stroke(theme.accent.opacity(0.35), lineWidth: 1))
            )
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 4)
    }

    private func tabCard(_ tab: BrowserTab) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                engine.selectTab(tab.id)
                screen = nil
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Group {
                        if tab.isPrivate {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(hex: 0x7C5CFF).opacity(0.22))
                                    .frame(width: 34, height: 34)
                                Image(systemName: "eye.slash.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color(hex: 0xB79BFF))
                            }
                        } else if tab.urlString.isEmpty {
                            Image("KleverLogo")
                                .resizable()
                                .interpolation(.high)
                                .scaledToFit()
                                .frame(width: 34, height: 34)
                        } else {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(theme.accent.opacity(0.16))
                                    .frame(width: 34, height: 34)
                                Image(systemName: "globe")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(theme.accent)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                    Text(tab.displayTitle)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(tab.isPrivate ? (tab.urlString.isEmpty ? "Приватная вкладка" : "Приватная • \(tab.host)") : (tab.urlString.isEmpty ? "Стартовая страница" : tab.host))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .lineLimit(1)
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(theme.card.opacity(0.95))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(
                                    tab.id == engine.activeTabID ? theme.accent : theme.accent.opacity(0.12),
                                    lineWidth: tab.id == engine.activeTabID ? 2 : 1
                                )
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                engine.closeTab(tab.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(theme.dim)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(theme.background.opacity(0.75)))
            }
            .buttonStyle(.plain)
            .padding(10)
        }
    }

    private var recentlyClosedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Недавно закрытые")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(engine.recentlyClosed) { entry in
                HStack(spacing: 10) {
                    Image(systemName: entry.isPrivate ? "eye.slash.fill" : "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(theme.accent)
                        .frame(width: 32, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(theme.accent.opacity(0.14))
                        )
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.title.isEmpty ? entry.url : entry.title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                        Text(entry.url)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(theme.dim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Button {
                        engine.reopenClosedTab(entry)
                        screen = nil
                    } label: {
                        Text("Вернуть")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(theme.ink)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(Capsule().fill(theme.accent))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .frame(height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.card.opacity(0.9)))
            }
        }
    }

    private var addCard: some View {
        Button {
            engine.newTab()
            screen = nil
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                Text("Новая вкладка")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundColor(theme.accent)
            .frame(maxWidth: .infinity, minHeight: 150)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(theme.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            )
        }
        .buttonStyle(.plain)
    }
}
