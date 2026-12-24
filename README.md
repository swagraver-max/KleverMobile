# Клевер для iPhone

Мобильная версия браузера **«Клевер»** для iOS (iPhone/iPad) с полностью новым интерфейсом.

Оригинальный десктопный «Клевер» (Electron/Chromium для Windows) создан **swagraver-max**: https://github.com/swagraver-max/klever

## Что это

Нативное iOS-приложение на SwiftUI + WKWebView — не порт Electron-кода, а заново написанный мобильный браузер в стиле и с возможностями Клевера:

- вкладки (несколько одновременно, карточки вкладок, сохранение между запусками);
- адресная строка с поиском и подсказками из истории и закладок;
- поисковые системы: Google (по умолчанию), Яндекс, DuckDuckGo;
- закладки, история, загрузки (файлы сохраняются в «Файлы» → На моём iPhone → Клевер → Downloads);
- темы оформления, как в десктопном Клевере: Фиолетовая (по умолчанию), Изумруд, Океан, Закат;
- новая стартовая страница с быстрыми ссылками (Яндекс, Google, YouTube, ВКонтакте, Telegram, Википедия, GitHub, Хабр) и недавними страницами;
- версия для ПК: десктопный интерфейс (вкладки и адресная строка сверху, экраны-окна как на компьютере) с поворотом телефона горизонтально — кнопка «(ПК)» в нижней панели и в меню, а также переключатель в настройках; отдельно — desktop user agent для сайтов; масштаб интерфейса ПК 50% / 75% / 100%;
- свои стили и скрипты для сайтов: в настройках можно указать сайт (например, `youtube.com`) и CSS-код (и/или JavaScript), который автоматически применяется на этом сайте;
- тёмная тема для сайтов: сайты, поддерживающие `prefers-color-scheme: dark`, сразу открываются в тёмном оформлении;
- «жидкое стекло» (Liquid Glass) для кнопок нижней панели и панели браузера — включается и настраивается в настройках (прозрачность и свечение);
- фоны новой вкладки, как в десктопном Клевере: Градиент, Горы, Сакура, Цветение, Minecraft;
- мастер первого запуска: выбор поисковика, темы и фона новой вкладки;
- менеджер паролей на Keychain (раздел «Пароли» в библиотеке), кнопка «Поделиться страницей», очистка кэша сайтов;
- ссылки `target="_blank"` открываются в новой вкладке, файлы скачиваются через WKDownload.

## Ограничения неподписанной сборки

Приложение собирается без подписи через GitHub Actions. Работают локальные функции, сеть, камера, микрофон, файлы, локальные данные. Не работают расширения Chrome (WKWebView их не поддерживает), синхронизация с десктопным Клевером и пароли/куки из десктопной версии — мобильный Клевер хранит свои данные отдельно. Данные десктопного Клевера в `%APPDATA%\klever` не затрагиваются.

## Сборка

Требуется macOS с Xcode и [XcodeGen](https://github.com/yonaskolb/XcodeGen), либо GitHub Actions (workflow `.github/workflows/build.yml`):

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Klever.xcodeproj -scheme Klever -sdk iphoneos -configuration Release \
  -derivedDataPath build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
mkdir -p Payload && cp -r build/Build/Products/Release-iphoneos/Klever.app Payload/
zip -r Klever.ipa Payload
```

Готовый `.ipa` — артефакт `Klever-IPA` в GitHub Actions.

## Структура

- `Klever/KleverApp.swift` — точка входа;
- `Klever/BrowserEngine.swift` — движок: вкладки, WKWebView, история, закладки, загрузки, настройки;
- `Klever/Models.swift`, `Klever/KleverTheme.swift` — модели и темы;
- `Klever/WebContainerView.swift` — мост SwiftUI ↔ WKWebView;
- `Klever/RootView.swift` — главный экран и нижняя панель;
- `Klever/StartPageView.swift` — стартовая страница;
- `Klever/AddressOverlayView.swift` — поиск/адресная строка и меню;
- `Klever/TabsView.swift`, `Klever/LibraryView.swift`, `Klever/SettingsView.swift` — вкладки, библиотека, настройки;
- `project.yml` — спецификация XcodeGen; `Klever/Info.plist` — разрешения и ATS.

## Лицензия

GNU General Public License v3.0 (см. `LICENSE`), как и у оригинального Клевера. Copyright (C) 2026 swagraver-max.
