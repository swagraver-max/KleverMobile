import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @State private var step: Int = 0

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            LinearGradient(
                colors: [theme.background, theme.background, theme.accent2.opacity(0.25)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            KleverBackgroundView(theme: theme)
                .opacity(0.7)

            VStack(spacing: 12) {
                HStack {
                    Text("Шаг \(step + 1) из 4")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(theme.dim)
                    Spacer()
                    Button("Пропустить") {
                        finish()
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        switch step {
                        case 0:
                            welcomeStep
                        case 1:
                            searchStep
                        case 2:
                            appearanceStep
                        default:
                            readyStep
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var brandLogo: some View {
        Image("KleverLogo")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: 86, height: 86)
            .shadow(color: Color(hex: 0x3CE39A).opacity(0.3), radius: 16, x: 0, y: 6)
    }

    private var welcomeStep: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 12)
            brandLogo
            Text("Клевер")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Давайте настроим браузер под вас: поиск, тему и фон новой вкладки.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
            Button {
                step = 1
            } label: {
                Text("Начать")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
        .padding(.horizontal, 10)
    }

    private var searchStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Как вам удобнее искать?")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Это можно поменять в любой момент в настройках")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
            ForEach(SearchEngine.allCases) { item in
                Button {
                    engine.setSearchEngine(item)
                } label: {
                    HStack(spacing: 12) {
                        engineMark(item)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(theme.text)
                            Text(engineSubtitle(item))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(theme.dim)
                        }
                        Spacer(minLength: 0)
                        if engine.settings.searchEngine == item {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(theme.accent)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 64)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(theme.card.opacity(0.95))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(
                                        engine.settings.searchEngine == item ? theme.accent : theme.accent.opacity(0.15),
                                        lineWidth: engine.settings.searchEngine == item ? 2 : 1
                                    )
                            )
                    )
                }
                .buttonStyle(.plain)
            }
            Button {
                step = 2
            } label: {
                Text("Далее")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private func engineMark(_ item: SearchEngine) -> some View {
        switch item {
        case .google:
            Image("BrandGoogle")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 34, height: 34)
        case .yandex:
            Image("BrandYandex")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 34, height: 34)
        case .ddg:
            ZStack {
                Circle()
                    .fill(theme.accent.opacity(0.18))
                    .frame(width: 34, height: 34)
                Text("D")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(theme.accent)
            }
        }
    }

    private func engineSubtitle(_ item: SearchEngine) -> String {
        switch item {
        case .google: return "Самый популярный поиск"
        case .yandex: return "Русскоязычный поиск"
        case .ddg: return "Приватный поиск"
        }
    }

    private var appearanceStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Выберите настроение")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Тема")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.1)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(KleverTheme.allCases) { item in
                    Button {
                        engine.setTheme(item)
                    } label: {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [item.accent, item.accent2],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 26, height: 26)
                            Text(item.title)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(theme.text)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(theme.card.opacity(0.95))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(
                                            item == engine.settings.theme ? theme.accent : theme.accent.opacity(0.15),
                                            lineWidth: item == engine.settings.theme ? 2 : 1
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Фон новой вкладки")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.1)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(BackgroundStyle.allCases) { item in
                        Button {
                            engine.setBackground(item)
                        } label: {
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(backgroundSwatch(item))
                                    .frame(width: 92, height: 58)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(
                                                engine.settings.background == item ? theme.accent : theme.accent.opacity(0.15),
                                                lineWidth: engine.settings.background == item ? 2 : 1
                                            )
                                    )
                                Text(item.title)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(engine.settings.background == item ? theme.text : theme.dim)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            Toggle(isOn: Binding(get: { engine.settings.bookmarksBar }, set: { engine.setBookmarksBar($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Панель закладок")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                    Text("Показывать закладки под адресной строкой")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                }
            }
            .tint(theme.accent)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.card.opacity(0.95)))
            Button {
                step = 3
            } label: {
                Text("Далее")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    private func backgroundSwatch(_ item: BackgroundStyle) -> LinearGradient {
        switch item {
        case .gradient:
            return LinearGradient(colors: [theme.background, theme.accent2.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        case .mountains:
            return LinearGradient(colors: [Color(hex: 0x0A1024), Color(hex: 0x3A3B7A)], startPoint: .top, endPoint: .bottom)
        case .sakura:
            return LinearGradient(colors: [Color(hex: 0x1A0F1E), Color(hex: 0xB84A6A)], startPoint: .top, endPoint: .bottom)
        case .blossom:
            return LinearGradient(colors: [theme.accent2.opacity(0.5), Color(hex: 0xFF9EC4).opacity(0.7)], startPoint: .top, endPoint: .bottom)
        case .minecraft:
            return LinearGradient(colors: [Color(hex: 0x1B3B4A), Color(hex: 0x388E3C), Color(hex: 0x6D4C41)], startPoint: .top, endPoint: .bottom)
        case .custom:
            return LinearGradient(colors: [theme.background, theme.accent.opacity(0.5)], startPoint: .top, endPoint: .bottom)
        }
    }

    private var readyStep: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 12)
            brandLogo
            Text("Всё готово!")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Клевер настроен. Тёмная тема сайтов, жидкое стекло и свои CSS-правила — всё это можно изменить в настройках.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
            Button {
                finish()
            } label: {
                Text("Начать пользоваться")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
        .padding(.horizontal, 10)
    }

    private func finish() {
        engine.completeOnboarding()
    }
}
