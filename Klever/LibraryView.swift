import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum LibrarySection: String, CaseIterable, Identifiable {
    case history = "История"
    case bookmarks = "Закладки"
    case downloads = "Загрузки"
    case passwords = "Пароли"

    var id: String { rawValue }
}

struct LibraryView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @Binding var screen: KleverScreen?
    @StateObject private var passwordStore = PasswordStore.shared
    @State private var section: LibrarySection = .history
    @State private var confirmClearHistory = false
    @State private var showAddPassword = false
    @State private var showImportPasswords = false
    @State private var showImportBookmarks = false

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            LinearGradient(
                colors: [theme.background, theme.background, theme.accent2.opacity(0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                header
                sectionPicker
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        switch section {
                        case .history:
                            historyContent
                        case .bookmarks:
                            bookmarksContent
                        case .downloads:
                            downloadsContent
                        case .passwords:
                            passwordsContent
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
            }
        }
        .confirmationDialog("Очистить историю?", isPresented: $confirmClearHistory, titleVisibility: .visible) {
            Button("Очистить", role: .destructive) {
                engine.clearHistory()
            }
            Button("Отмена", role: .cancel) { }
        }
        .sheet(isPresented: $showAddPassword) {
            AddPasswordSheet(theme: theme) { site, login, password in
                passwordStore.add(site: site, login: login, password: password)
            }
        }
        .fileImporter(isPresented: $showImportPasswords, allowedContentTypes: [UTType.commaSeparatedText, UTType.plainText], allowsMultipleSelection: false) { result in
            handlePasswordImport(result)
        }
        .fileImporter(isPresented: $showImportBookmarks, allowedContentTypes: [UTType.html, UTType.text], allowsMultipleSelection: false) { result in
            handleBookmarkImport(result)
        }
    }

    private func handlePasswordImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return }
        let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .windowsCP1251)
            ?? ""
        let parsed = ImportParsers.parsePasswordsCSV(text)
        engine.importPasswords(parsed)
    }

    private func handleBookmarkImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return }
        let html = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .windowsCP1251)
            ?? ""
        let items = ImportParsers.parseBookmarksHTML(html)
        for item in items {
            engine.addBookmark(url: item.url, title: item.title)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Библиотека")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                Text("История, закладки и загрузки")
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

    private var sectionPicker: some View {
        HStack(spacing: 8) {
            ForEach(LibrarySection.allCases) { item in
                Button {
                    section = item
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(section == item ? theme.ink : theme.dim)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(section == item ? theme.accent : theme.card)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var historyContent: some View {
        if engine.history.isEmpty {
            emptyState(
                icon: "clock.arrow.circlepath",
                title: "История пуста",
                subtitle: "Страницы, которые вы открываете, появятся здесь."
            )
        } else {
            ForEach(engine.history) { entry in
                rowCard(
                    icon: "clock.fill",
                    title: entry.displayTitle,
                    subtitle: "\(entry.host) • \(entry.date.formatted(date: .numeric, time: .shortened))",
                    onOpen: { openURL(entry.url) },
                    onDelete: { engine.removeHistory(entry.id) }
                )
            }
            Button {
                confirmClearHistory = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("Очистить историю")
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(Color(hex: 0xFF6B6B))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(hex: 0xFF6B6B).opacity(0.12))
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var bookmarksContent: some View {
        if engine.bookmarks.isEmpty {
            emptyState(
                icon: "star",
                title: "Закладок пока нет",
                subtitle: "Откройте адресную строку и нажмите «Добавить в закладки»."
            )
        } else {
            ForEach(engine.bookmarks) { bookmark in
                rowCard(
                    icon: "star.fill",
                    title: bookmark.displayTitle,
                    subtitle: bookmark.host,
                    onOpen: { openURL(bookmark.url) },
                    onDelete: { engine.removeBookmark(bookmark.id) }
                )
            }
        }
        Button {
            showImportBookmarks = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down")
                Text("Импорт закладок из HTML")
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(theme.accent)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(theme.accent.opacity(0.12))
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    @ViewBuilder
    private var downloadsContent: some View {
        if engine.downloads.isEmpty {
            emptyState(
                icon: "tray.and.arrow.down",
                title: "Загрузок пока нет",
                subtitle: "Файлы с сайтов сохраняются в приложение «Файлы» → На моём iPhone → Клевер → Downloads."
            )
        } else {
            ForEach(engine.downloads) { item in
                downloadRow(item)
            }
            Text("Файлы сохраняются в приложении «Файлы» → На моём iPhone → Клевер → Downloads.")
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var passwordsContent: some View {
        if passwordStore.items.isEmpty {
            emptyState(
                icon: "key.fill",
                title: "Паролей пока нет",
                subtitle: "Сохраняйте логины и пароли от сайтов. Они хранятся только на этом iPhone в защищённом хранилище Keychain."
            )
        } else {
            ForEach(passwordStore.items) { item in
                passwordRow(item)
            }
        }
        Button {
            showAddPassword = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                Text("Добавить пароль")
            }
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundColor(theme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.accent))
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
        Button {
            showImportPasswords = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down")
                Text("Импорт паролей из CSV")
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(theme.accent)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(theme.accent.opacity(0.12))
            )
        }
        .buttonStyle(.plain)
    }

    private func passwordRow(_ item: SavedPassword) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(theme.accent.opacity(0.14))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(item.displaySite)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
                Text("\(item.login) • ••••••")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button {
                UIPasteboard.general.string = item.password
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Button {
                passwordStore.delete(item.id)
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
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
    }

    private func downloadRow(_ item: DownloadItem) -> some View {
        let kind = KleverFileKind.detect(item.path)
        let exists = FileManager.default.fileExists(atPath: item.path)
        let fileURL = URL(fileURLWithPath: item.path)
        let tint = kind.color(accent: theme.accent)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(tint)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(tint.opacity(0.14))
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.filename)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.text)
                        .lineLimit(1)
                    Text("\(kind.label) • \(item.sizeText)")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if exists {
                    ShareLink(item: fileURL) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.accent)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(theme.accent.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    engine.removeDownload(item)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(theme.dim)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(theme.background.opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
            if let hint = kind.hint {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: kind == .ipa ? "checkmark.seal.fill" : "info.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(tint)
                    Text(hint)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(0.10))
                )
            }
            if kind == .ipa && exists {
                ShareLink(item: fileURL) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Установить через сайдлоадер")
                    }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(theme.accent)
                    )
                }
                .buttonStyle(.plain)
                sideloaderRow(item)
            }
            if kind == .ipa && !exists {
                Text("Файл удалён с устройства — скачайте его заново.")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(Color(hex: 0xFFB86B))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
    }

    @ViewBuilder
    private func sideloaderRow(_ item: DownloadItem) -> some View {
        if let source = item.sourceURL,
           source.lowercased().hasPrefix("https://"),
           let encoded = source.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
            let sideStore = URL(string: "sidestore://install?url=\(encoded)")
            let altStore = URL(string: "altstore://install?url=\(encoded)")
            let hasSideStore = sideStore.map { UIApplication.shared.canOpenURL($0) } ?? false
            let hasAltStore = altStore.map { UIApplication.shared.canOpenURL($0) } ?? false
            if hasSideStore || hasAltStore {
                HStack(spacing: 8) {
                    if hasSideStore, let url = sideStore {
                        Button {
                            UIApplication.shared.open(url)
                        } label: {
                            sideloaderChip("Установить через SideStore")
                        }
                        .buttonStyle(.plain)
                    }
                    if hasAltStore, let url = altStore {
                        Button {
                            UIApplication.shared.open(url)
                        } label: {
                            sideloaderChip("AltStore")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func sideloaderChip(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundColor(theme.accent)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(theme.accent.opacity(0.14))
            )
    }

    private func rowCard(icon: String, title: String, subtitle: String, onOpen: @escaping () -> Void, onDelete: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.accent)
                        .frame(width: 36, height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(theme.accent.opacity(0.14))
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                            .lineLimit(1)
                        Text(subtitle)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(theme.dim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onDelete) {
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
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.9)))
    }

    private func emptyState(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 68, height: 68)
                .background(Circle().fill(theme.accent.opacity(0.12)))
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text(subtitle)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
    }

    private func openURL(_ url: String) {
        guard let tab = engine.activeTab else { return }
        engine.navigate(tabID: tab.id, to: url)
        screen = nil
    }
}

struct AddPasswordSheet: View {
    @Environment(\.dismiss) private var dismiss
    let theme: KleverTheme
    let onSave: (String, String, String) -> Void

    @State private var site: String = ""
    @State private var login: String = ""
    @State private var password: String = ""

    private var canSave: Bool {
        !site.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !login.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Новый пароль")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(theme.text)
                    Spacer()
                    Button("Отмена") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                }
                field(title: "Сайт", placeholder: "example.com", text: $site, secure: false)
                field(title: "Логин", placeholder: "email или имя", text: $login, secure: false)
                field(title: "Пароль", placeholder: "пароль", text: $password, secure: true)
                Button {
                    let trimmedSite = site.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedLogin = login.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedSite.isEmpty, !trimmedLogin.isEmpty, !password.isEmpty else { return }
                    onSave(trimmedSite, trimmedLogin, password)
                    dismiss()
                } label: {
                    Text("Сохранить")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(theme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.accent))
                }
                .buttonStyle(.plain)
                .disabled(!canSave)
                .opacity(canSave ? 1.0 : 0.5)
                Text("Пароли хранятся в защищённом хранилище iPhone (Keychain) и не покидают устройство.")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                Spacer(minLength: 0)
            }
            .padding(20)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    @ViewBuilder
    private func field(title: String, placeholder: String, text: Binding<String>, secure: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
            Group {
                if secure {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundColor(theme.text)
            .tint(theme.accent)
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(theme.accent.opacity(0.25), lineWidth: 1)
                    )
            )
        }
    }
}