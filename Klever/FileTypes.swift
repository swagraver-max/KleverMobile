import SwiftUI

enum KleverFileKind {
    case ipa
    case android
    case windows
    case mac
    case archive
    case pdf
    case image
    case video
    case audio
    case document
    case other

    static func detect(_ path: String) -> KleverFileKind {
        let ext = (path as NSString).pathExtension.lowercased()
        switch ext {
        case "ipa": return .ipa
        case "apk", "aab", "xapk": return .android
        case "exe", "msi", "bat", "cmd": return .windows
        case "dmg", "pkg": return .mac
        case "zip", "rar", "7z", "tar", "gz": return .archive
        case "pdf": return .pdf
        case "png", "jpg", "jpeg", "gif", "webp", "heic", "bmp", "tiff": return .image
        case "mp4", "mov", "mkv", "avi", "webm", "m4v": return .video
        case "mp3", "m4a", "wav", "flac", "aac", "ogg": return .audio
        case "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "rtf", "csv", "json", "md": return .document
        default: return .other
        }
    }

    var label: String {
        switch self {
        case .ipa: return "Приложение для iPhone (IPA)"
        case .android: return "Приложение для Android"
        case .windows: return "Программа для Windows"
        case .mac: return "Программа для Mac"
        case .archive: return "Архив"
        case .pdf: return "PDF-документ"
        case .image: return "Изображение"
        case .video: return "Видео"
        case .audio: return "Аудио"
        case .document: return "Документ"
        case .other: return "Файл"
        }
    }

    var hint: String? {
        switch self {
        case .ipa:
            return "Это IPA-файл для iPhone. Нажмите «Установить через сайдлоадер» — откроется меню «Поделиться», выберите установщик (SideStore, AltStore, Feather, Scarlet и др.), и он подпишет и установит приложение прямо на телефоне, без компьютера."
        case .android:
            return "Это файл для Android — на iPhone его не открыть и не установить."
        case .windows:
            return "Это файл для Windows — на iPhone его не запустить."
        case .mac:
            return "Это файл для Mac — на iPhone его не запустить."
        default:
            return nil
        }
    }

    var systemImage: String {
        switch self {
        case .ipa: return "square.and.arrow.down.fill"
        case .android: return "phone.fill"
        case .windows: return "desktopcomputer"
        case .mac: return "laptopcomputer"
        case .archive: return "archivebox.fill"
        case .pdf: return "doc.richtext.fill"
        case .image: return "photo.fill"
        case .video: return "play.rectangle.fill"
        case .audio: return "music.note"
        case .document: return "doc.text.fill"
        case .other: return "doc.fill"
        }
    }

    func color(accent: Color) -> Color {
        switch self {
        case .ipa: return Color(hex: 0x3CE39A)
        case .android: return Color(hex: 0x3DDC84)
        case .windows: return Color(hex: 0x4CC2FF)
        case .mac: return Color(hex: 0xB8C2CE)
        case .archive: return Color(hex: 0xFFB86B)
        case .pdf: return Color(hex: 0xFF6B6B)
        case .image: return Color(hex: 0xB79BFF)
        case .video: return Color(hex: 0xFF8FC7)
        case .audio: return Color(hex: 0xF08AE0)
        case .document: return accent
        case .other: return accent
        }
    }
}
