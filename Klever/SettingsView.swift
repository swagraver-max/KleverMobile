import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @Binding var screen: KleverScreen?
    @State private var confirmReset = false

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            LinearGradient(
                colors: [theme.background, theme.background, theme.accent2.opacity(0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 10) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        sectionTitle("Интерфейс")
                        desktopLayoutRow
                        sectionTitle("Цвет интерфейса")
                        themeGrid
                        sectionTitle("Поисковая система")
                        engineList
                        sectionTitle("Сайты")
                        desktopRow
                        sectionTitle("Данные")
                        resetRow
                        aboutCard
                            .padding(.top, 6)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
            }
        }
        .confirmationDialog("Удалить все данные браузера?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                engine.resetContent()
            }
            Button("Отмена", role: .cancel) { }
        } message: {
            Text("История, закладки, загрузки и вкладки будут удалены. Тема и поисковая система сохранятся.")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Настройки")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("Клевер для iPhone")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
            }
            Spacer()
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
        .padding(.bottom, 2)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(theme.dim)
            .kerning(1.1)
            .padding(.leading, 4)
            .padding(.top, 4)
    }

    private var themeGrid: some View {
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
                            .frame(width: 28, height: 28)
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(item == engine.settings.theme ? 0.9 : 0.0), lineWidth: 2)
                            )
                        Text(item.title)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if item == engine.settings.theme {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(theme.accent)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(theme.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(
                                        item == engine.settings.theme ? theme.accent : theme.accent.opacity(0.15),
                                        lineWidth: item == engine.settings.theme ? 1.5 : 1
                                    )
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var engineList: some View {
        VStack(spacing: 0) {
            ForEach(SearchEngine.allCases) { item in
                Button {
                    engine.setSearchEngine(item)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(theme.accent.opacity(0.15))
                                .frame(width: 32, height: 32)
                            Text(item.letter)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(theme.accent)
                        }
                        Text(item.title)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                        Spacer()
                        if engine.settings.searchEngine == item {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(theme.accent)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if item != SearchEngine.allCases.last {
                    Divider()
                        .background(theme.accent.opacity(0.1))
                        .padding(.leading, 56)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var desktopLayoutRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Версия для ПК (как на компьютере)")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("Весь интерфейс как на ПК: вкладки и адресная строка сверху, окна как в десктопном браузере. Телефон поворачивается горизонтально.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { engine.settings.desktopLayout }, set: { engine.setDesktopLayout($0) }))
                .labelsHidden()
                .tint(theme.accent)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var desktopRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Версия для ПК для сайтов")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("Сайты открываются в полной версии (User-Agent как на компьютере)")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { engine.settings.desktopSite }, set: { engine.setDesktopSite($0) }))
                .labelsHidden()
                .tint(theme.accent)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var resetRow: some View {
        Button {
            confirmReset = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: 0xFF6B6B))
                    .frame(width: 34, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(hex: 0xFF6B6B).opacity(0.12))
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Сбросить данные браузера")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(hex: 0xFF6B6B))
                    Text("История, закладки, загрузки и вкладки")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
        }
        .buttonStyle(.plain)
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image("KleverLogo")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Клевер для iPhone")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(theme.text)
                    Text("Версия 1.0 • iOS 16+")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                }
                Spacer(minLength: 0)
            }
            Text("Мобильная версия браузера «Клевер» с новым интерфейсом: вкладки, история, закладки, загрузки и темы. Оригинальный десктопный Клевер создан swagraver-max.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: URL(string: "https://github.com/swagraver-max/klever")!) {
                HStack(spacing: 6) {
                    Image(systemName: "link")
                    Text("github.com/swagraver-max/klever")
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(theme.accent)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }
}
