import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct SettingsView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @Binding var screen: KleverScreen?
    @State private var confirmReset = false
    @State private var editingRule: CustomCodeRule?
    @State private var photoItem: PhotosPickerItem?
    @State private var showCustomFileImporter = false
    @State private var customLinkDraft: String = ""
    @State private var customError: String = ""
    @State private var isCheckingUpdates = false
    @State private var updateStatus: String = ""
    @State private var updateLink: URL?
    @State private var plusTapCount = 0
    @State private var showPlus = false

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
                        desktopScaleRow
                        bookmarksBarRow
                        sectionTitle("Цвет интерфейса")
                        themeGrid
                        sectionTitle("Фон новой вкладки")
                        backgroundPicker
                        if engine.settings.background == .custom {
                            customBackgroundControls
                        }
                        sectionTitle("Жидкое стекло (Liquid Glass)")
                        liquidGlassCard
                        sectionTitle("Поисковая система")
                        engineList
                        sectionTitle("Сайты")
                        darkSitesRow
                        desktopRow
                        pageZoomRow
                        sectionTitle("Свои стили и скрипты для сайтов (CSS / JavaScript)")
                        customRulesSection
                        sectionTitle("Оптимизация вкладок")
                        optimizationCard
                        sectionTitle("Данные")
                        clearCacheRow
                        resetRow
                        aboutCard
                            .padding(.top, 6)
                        if showPlus {
                            plusCard
                        }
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
        .sheet(item: $editingRule) { rule in
            CustomRuleEditorView(
                theme: theme,
                rule: rule,
                onSave: { updated in engine.saveCustomRule(updated) },
                onDelete: { id in engine.deleteCustomRule(id) }
            )
        }
        .onChange(of: photoItem) { newItem in
            guard let newItem = newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    DispatchQueue.main.async {
                        if engine.setCustomBackgroundData(data) {
                            customError = ""
                        } else {
                            customError = "Не удалось прочитать изображение. Выберите PNG, JPG или WebP."
                        }
                    }
                }
            }
        }
        .fileImporter(isPresented: $showCustomFileImporter, allowedContentTypes: [UTType.image], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url), engine.setCustomBackgroundData(data) {
                    customError = ""
                } else {
                    customError = "Формат не поддерживается. Нужен PNG, JPG или WebP (SVG сохраните как PNG)."
                }
            case .failure:
                customError = "Не удалось открыть файл"
            }
        }
        .onAppear {
            customLinkDraft = engine.settings.customBackgroundLink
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

    private var bookmarksBarRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Панель закладок")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("Показывать закладки под адресной строкой (в обычном и ПК-режиме)")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { engine.settings.bookmarksBar }, set: { engine.setBookmarksBar($0) }))
                .labelsHidden()
                .tint(theme.accent)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var customBackgroundControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            KleverBackgroundView(theme: theme)
                .frame(maxWidth: .infinity)
                .frame(height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(theme.accent.opacity(0.3), lineWidth: 1)
                )
            HStack(spacing: 8) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.fill")
                        Text("Из фото")
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.card))
                }
                .buttonStyle(.plain)
                Button {
                    showCustomFileImporter = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.fill")
                        Text("Из файлов")
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.card))
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 8) {
                TextField("Ссылка на картинку http(s)://…", text: $customLinkDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.URL)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(theme.text)
                    .tint(theme.accent)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.card))
                Button("Применить") {
                    let value = customLinkDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    let lower = value.lowercased()
                    if lower.hasPrefix("http://") || lower.hasPrefix("https://") {
                        engine.setCustomBackgroundLink(value)
                        customError = ""
                    } else {
                        customError = "Ссылка должна начинаться с http:// или https://"
                    }
                }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(theme.ink)
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.accent))
                .buttonStyle(.plain)
            }
            if !customError.isEmpty {
                Text(customError)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(Color(hex: 0xFF6B6B))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !engine.settings.customBackgroundFile.isEmpty || !engine.settings.customBackgroundLink.isEmpty {
                Button {
                    engine.clearCustomBackground()
                    customLinkDraft = ""
                    customError = ""
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                        Text("Удалить свою картинку")
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(hex: 0xFF6B6B))
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(hex: 0xFF6B6B).opacity(0.12))
                    )
                }
                .buttonStyle(.plain)
            }
            Text("PNG, JPG, WebP или GIF. SVG не поддерживается — сохраните картинку как PNG.")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var pageZoomRow: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Масштаб страницы сайта")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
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
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Button {
                engine.changePageZoom(by: 0.1)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(theme.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Button {
                engine.resetPageZoom()
            } label: {
                Text("100%")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(theme.dim)
                    .frame(width: 46, height: 34)
                    .background(Capsule().fill(theme.background.opacity(0.6)))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var optimizationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Режим оптимизации")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                    Text("Выгружать неактивные вкладки из памяти и восстанавливать при возврате")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Toggle("", isOn: Binding(get: { engine.settings.optimizationEnabled }, set: { engine.setOptimizationEnabled($0) }))
                    .labelsHidden()
                    .tint(theme.accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Усыплять неактивные вкладки через: \(Int(engine.settings.sleepAfterSeconds / 60)) мин")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
                Slider(
                    value: Binding(get: { engine.settings.sleepAfterSeconds }, set: { engine.setSleepAfterSeconds($0) }),
                    in: 60...1800,
                    step: 60
                )
                .tint(theme.accent)
            }
            HStack(spacing: 10) {
                Text("Порог числа вкладок: \(engine.settings.sleepTabThreshold)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
                Spacer()
                Button {
                    engine.setSleepTabThreshold(engine.settings.sleepTabThreshold - 1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(theme.accent)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(theme.accent.opacity(0.14)))
                }
                .buttonStyle(.plain)
                Button {
                    engine.setSleepTabThreshold(engine.settings.sleepTabThreshold + 1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(theme.accent)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(theme.accent.opacity(0.14)))
                }
                .buttonStyle(.plain)
            }
            Text("Если открыто больше вкладок, чем порог, неактивные усыпляются через минуту.")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
            Button {
                engine.sleepInactiveTabs(force: true)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "moon.zzz.fill")
                    Text("Усыпить фоновые вкладки")
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var plusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Клевер Плюс (демо)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Скрытый раздел для разработчика — выбор тарифа сохраняется в настройках.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
            HStack(spacing: 8) {
                ForEach(["Free", "Клевер Плюс", "Клевер Плюс Про"], id: \.self) { plan in
                    Button {
                        engine.setPlusPlan(plan)
                    } label: {
                        Text(plan)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(engine.settings.plusPlan == plan ? theme.ink : theme.dim)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(engine.settings.plusPlan == plan ? theme.accent : theme.background.opacity(0.6))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private func checkForUpdates() {
        guard !isCheckingUpdates else { return }
        isCheckingUpdates = true
        updateStatus = "Проверяю обновления…"
        updateLink = nil
        guard let url = URL(string: "https://api.github.com/repos/swagraver-max/KleverMobile/releases/latest") else {
            isCheckingUpdates = false
            updateStatus = "Не удалось проверить обновления"
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("KleverMobile", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { data, response, _ in
            DispatchQueue.main.async {
                isCheckingUpdates = false
                guard let http = response as? HTTPURLResponse else {
                    updateStatus = "Не удалось проверить обновления"
                    return
                }
                if http.statusCode == 200,
                   let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let tag = (json["tag_name"] as? String) ?? ""
                    if let link = json["html_url"] as? String {
                        updateLink = URL(string: link)
                    }
                    updateStatus = tag.isEmpty ? "Доступна новая версия" : "Последний релиз: \(tag)"
                } else {
                    updateStatus = "Релизов на GitHub пока нет (текущая версия 1.0.0 beta)"
                }
            }
        }.resume()
    }

    private var desktopScaleRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Масштаб интерфейса ПК")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(theme.text)
            Text("Чтобы в горизонтальном режиме помещались все иконки и названия")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
            HStack(spacing: 8) {
                ForEach([0.5, 0.75, 1.0], id: \.self) { value in
                    Button {
                        engine.setDesktopScale(value)
                    } label: {
                        Text("\(Int(value * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(isScale(value) ? theme.ink : theme.dim)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isScale(value) ? theme.accent : theme.card)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private func isScale(_ value: Double) -> Bool {
        abs(engine.settings.desktopScale - value) < 0.01
    }

    private var backgroundPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(BackgroundStyle.allCases) { item in
                    Button {
                        engine.setBackground(item)
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                backgroundPreview(item)
                                    .frame(width: 108, height: 66)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                if engine.settings.background == item {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(theme.accent, lineWidth: 2)
                                        .frame(width: 108, height: 66)
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 18))
                                        .foregroundColor(theme.accent)
                                }
                            }
                            Text(item.title)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(engine.settings.background == item ? theme.text : theme.dim)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private func backgroundPreview(_ item: BackgroundStyle) -> some View {
        switch item {
        case .gradient:
            LinearGradient(colors: [theme.background, theme.accent2.opacity(0.6)], startPoint: .top, endPoint: .bottom)
        case .mountains:
            LinearGradient(colors: [Color(hex: 0x0A1024), Color(hex: 0x3A3B7A)], startPoint: .top, endPoint: .bottom)
        case .sakura:
            LinearGradient(colors: [Color(hex: 0x1A0F1E), Color(hex: 0xB84A6A)], startPoint: .top, endPoint: .bottom)
        case .blossom:
            LinearGradient(colors: [theme.accent2.opacity(0.5), Color(hex: 0xFF9EC4).opacity(0.6)], startPoint: .top, endPoint: .bottom)
        case .minecraft:
            LinearGradient(colors: [Color(hex: 0x1B3B4A), Color(hex: 0x388E3C), Color(hex: 0x6D4C41)], startPoint: .top, endPoint: .bottom)
        case .custom:
            LinearGradient(colors: [theme.background, theme.accent.opacity(0.5)], startPoint: .top, endPoint: .bottom)
        }
    }

    private var liquidGlassCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Жидкое стекло для кнопок")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                    Text("Стеклянный эффект для всех кнопок снизу и панели браузера")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Toggle("", isOn: Binding(get: { engine.settings.liquidGlassEnabled }, set: { engine.setLiquidGlassEnabled($0) }))
                    .labelsHidden()
                    .tint(theme.accent)
            }
            if engine.settings.liquidGlassEnabled {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Прозрачность: \(Int(engine.settings.liquidGlassIntensity * 100))%")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.dim)
                    Slider(
                        value: Binding(get: { engine.settings.liquidGlassIntensity }, set: { engine.setLiquidGlassIntensity($0) }),
                        in: 0...1
                    )
                    .tint(theme.accent)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Свечение: \(Int(engine.settings.liquidGlassGlow * 100))%")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.dim)
                    Slider(
                        value: Binding(get: { engine.settings.liquidGlassGlow }, set: { engine.setLiquidGlassGlow($0) }),
                        in: 0...1
                    )
                    .tint(theme.accent)
                }
                HStack(spacing: 10) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(theme.accent)
                        .frame(width: 40, height: 40)
                        .kleverGlass(glassPreview, cornerRadius: 14)
                    Text("(ПК)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(theme.accent)
                        .frame(width: 48, height: 40)
                        .kleverGlass(glassPreview, cornerRadius: 14)
                    Text("Предпросмотр")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var glassPreview: LiquidGlassStyle {
        LiquidGlassStyle(
            enabled: engine.settings.liquidGlassEnabled,
            intensity: engine.settings.liquidGlassIntensity,
            glow: engine.settings.liquidGlassGlow,
            theme: theme
        )
    }

    private var darkSitesRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Тёмная тема для сайтов")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("Сайты, которые поддерживают чёрную тему, сразу открываются в тёмном оформлении (prefers-color-scheme: dark).")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { engine.settings.darkSites }, set: { engine.setDarkSites($0) }))
                .labelsHidden()
                .tint(theme.accent)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private var customRulesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Добавьте сайт (например, youtube.com) и CSS-код — он применится на этом сайте. Можно добавить и JavaScript. Сгенерируйте код в нейросети и вставьте сюда.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .fixedSize(horizontal: false, vertical: true)
            if engine.settings.customRules.isEmpty {
                Text("Пока нет ни одного правила")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.card))
            } else {
                ForEach(engine.settings.customRules) { rule in
                    customRuleRow(rule)
                }
            }
            Button {
                editingRule = CustomCodeRule()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                    Text("Добавить CSS / JavaScript")
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.accent))
            }
            .buttonStyle(.plain)
        }
    }

    private func customRuleRow(_ rule: CustomCodeRule) -> some View {
        HStack(spacing: 10) {
            Button {
                editingRule = rule
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.accent)
                        .frame(width: 36, height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(theme.accent.opacity(0.14))
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rule.isGlobal ? "Все сайты" : rule.site)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                        Text(ruleSummary(rule))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(theme.dim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if !rule.enabled {
                        Text("выкл")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(theme.dim)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(Capsule().fill(theme.background.opacity(0.6)))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                engine.deleteCustomRule(rule.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(theme.dim)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(theme.background.opacity(0.6)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 60)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
    }

    private func ruleSummary(_ rule: CustomCodeRule) -> String {
        var parts: [String] = []
        if !rule.css.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { parts.append("CSS") }
        if !rule.js.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { parts.append("JavaScript") }
        return parts.isEmpty ? "Код не добавлен" : parts.joined(separator: " + ")
    }

    private var clearCacheRow: some View {
        Button {
            engine.clearWebCache()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.clockwise.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 34, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(theme.accent.opacity(0.14))
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Очистить кэш сайтов")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                    Text("Кэш и временные файлы. Входы на сайты и пароли сохранятся")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
        }
        .buttonStyle(.plain)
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
                    Text("Версия 1.0.0 beta • iOS 16+")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .onTapGesture {
                            plusTapCount += 1
                            if plusTapCount >= 5 {
                                showPlus = true
                            }
                        }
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
            Button {
                checkForUpdates()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(isCheckingUpdates ? "Проверяю…" : "Проверить обновления")
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(theme.accent)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Capsule().fill(theme.accent.opacity(0.12)))
            }
            .buttonStyle(.plain)
            .disabled(isCheckingUpdates)
            if !updateStatus.isEmpty {
                Text(updateStatus)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let updateLink = updateLink {
                Link(destination: updateLink) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.right.square")
                        Text("Открыть релиз на GitHub")
                    }
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.accent)
                }
            }
            Link(destination: URL(string: "https://www.donationalerts.com/r/artemkaboost")!) {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                    Text("Поддержать проект · Donation Alerts · Артёмка Буст")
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
