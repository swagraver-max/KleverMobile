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
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(engine.tabs) { tab in
                            tabCard(tab)
                        }
                        addCard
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
                        if tab.urlString.isEmpty {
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
                    Text(tab.urlString.isEmpty ? "Стартовая страница" : tab.host)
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
