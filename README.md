# Клевер для iPhone

Мобильная версия браузера **«Клевер»** для iOS (iPhone/iPad) с полностью новым интерфейсом.

Текущая версия: **1.1.1**

Оригинальный десктопный «Клевер» (Electron/Chromium для Windows) создан **swagraver-max**: https://github.com/swagraver-max/klever

## Что это

Нативное iOS-приложение на SwiftUI + WKWebView — не порт Electron-кода, а заново написанный мобильный браузер в стиле и с возможностями Клевера:

- вкладки (несколько одновременно, карточки вкладок, сохранение между запусками);
- адресная строка с поиском и подсказками из истории и закладок;
- поисковые системы: Google (по умолчанию), Яндекс, DuckDuckGo, Bing, Brave, Ecosia — с удалёнными поисковыми подсказками;
- закладки, история, загрузки (файлы сохраняются в «Файлы» → На моём iPhone → Клевер → Downloads);
- темы оформления, как в десктопном Клевере: Фиолетовая (по умолчанию), Изумруд, Океан, Закат;
- новая стартовая страница с быстрыми ссылками (Яндекс, Google, YouTube, ВКонтакте, Telegram, Википедия, GitHub, Хабр) и недавними страницами;
- версия для ПК: десктопный интерфейс (вкладки и адресная строка сверху, экраны-окна как на компьютере) с поворотом телефона горизонтально — кнопка «(ПК)» в нижней панели и в меню, а также переключатель в настройках; отдельно — desktop user agent для сайтов; масштаб интерфейса ПК 50% / 75% / 100%;
- свои стили и скрипты для сайтов: в настройках можно указать сайт (например, `youtube.com`) и CSS-код (и/или JavaScript), который автоматически применяется на этом сайте;
- тёмная тема для сайтов: сайты, поддерживающие `prefers-color-scheme: dark`, сразу открываются в тёмном оформлении;
- «жидкое стекло» (Liquid Glass): на iOS 26+ используется нативный `.glassEffect()` и `GlassEffectContainer`, на iOS 17–25 — `.ultraThinMaterial` с преломлением через Metal-шейдер `kleverGlassRefraction`, градиентной обводкой, многослойными тенями и бликом, следующим за пальцем; нажатия — с пружинной физикой и тактильным сжатием; включается и настраивается в настройках (прозрачность и свечение);
- фоны новой вкладки, как в десктопном Клевере: Градиент, Горы, Сакура, Цветение, Minecraft;
- новый мастер первого запуска с анимациями: выбор поисковика (Google, Яндекс, DuckDuckGo, Bing, Brave, Ecosia), быстрый вход в аккаунты Google (Gmail), Яндекс, Microsoft (Outlook) через страницы сервисов и Apple через системный Sign in with Apple (Face ID / пароль Apple ID, без открытия iCloud), выбор темы и фона новой вкладки; анимированный фон-аврора, пружинные переходы шагов, прогресс-бар и эффект искр на финальном экране;
- менеджер паролей на Keychain (раздел «Пароли» в библиотеке) с автозаполнением форм на сайтах, импорт паролей из CSV и закладок из HTML, кнопка «Поделиться страницей», очистка кэша сайтов;
- 24 темы оформления (палитры из десктопного Клевера: Рассвет, Полночь, Осень, Багровый, Коралл, Мандарин, Медовый, Лайм, Хвойный, Бирюза, Бриз, Небо, Индиго, Слива, Фуксия, Сакура, Терракота, Песок, Графит, Мята и базовые четыре);
- своя картинка фона новой вкладки: из «Фото», из «Файлов» (PNG/JPG/WebP/GIF) или по ссылке http(s)://, с превью и удалением;
- подсказки доменов email при вводе «@» (как в десктопном Клевере), удалённые поисковые подсказки Google/Яндекс/DuckDuckGo/Bing/Brave/Ecosia в адресной строке;
- кнопка «Режим ИИ» (Google AI Mode) на стартовой странице, масштаб страницы сайта 50–200% (в меню и настройках), панель закладок под адресной строкой (в обычном и ПК-режиме, переключатель в настройках и онбординге);
- часы/дата и приветствие на стартовой странице, кнопка «Поддержать проект» (Donation Alerts), проверка обновлений по GitHub Releases, оптимизация вкладок (выгрузка неактивных WKWebView, порог числа вкладок, кнопка «Усыпить фоновые вкладки»), горячие клавиши для внешней клавиатуры (Cmd+T/W/L/R/+/−/0), скрытый демо-раздел «Клевер Плюс» (5 нажатий по версии в настройках);
- ссылки `target="_blank"` открываются в новой вкладке, файлы скачиваются через WKDownload.

## Релизы

Каждая версия публикуется на GitHub в разделе [Releases](../../releases) вместе с неподписанным `.ipa` и этим `README.md`.

- **v1.1.1** — нативный Sign in with Apple в онбординге (системный лист Apple ID с Face ID / паролем вместо открытия iCloud), entitlements `com.apple.developer.applesignin`, описание Face ID, обновлённая карточка Apple с статусом входа.
- **v1.1.0** — новый онбординг с выбором из 6 поисковиков и входом в аккаунты Google/Яндекс/Microsoft/Apple, переписанный Liquid Glass (нативный `.glassEffect()` для iOS 26+, Metal-шейдер преломления в fallback), сборка на Xcode 26.3 с iOS 26 SDK.
- **v1.0.0-beta** — первый публичный релиз.

## Ограничения неподписанной сборки

Приложение собирается без подписи через GitHub Actions. Работают локальные функции, сеть, камера, микрофон, файлы, локальные данные. Не работают расширения Chrome (WKWebView их не поддерживает), синхронизация с десктопным Клевером и пароли/куки из десктопной версии — мобильный Клевер хранит свои данные отдельно. Данные десктопного Клевера в `%APPDATA%\klever` не затрагиваются.

## Сборка

Требуется macOS с Xcode 26 (iOS 26 SDK) и [XcodeGen](https://github.com/yonaskolb/XcodeGen), либо GitHub Actions (workflow `.github/workflows/build.yml`). В Xcode 26 Metal-компилятор ставится отдельно: `xcodebuild -downloadComponent MetalToolchain`.

```bash
brew install xcodegen
xcodebuild -downloadComponent MetalToolchain
xcodegen generate
xcodebuild -project Klever.xcodeproj -scheme Klever -sdk iphoneos -configuration Release \
  -derivedDataPath build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
mkdir -p Payload && cp -r build/Build/Products/Release-iphoneos/Klever.app Payload/
zip -r Klever.ipa Payload
```

Готовый `.ipa` — артефакт `Klever-IPA` в GitHub Actions и ассет соответствующего релиза.

## Структура

- `Klever/KleverApp.swift` — точка входа;
- `Klever/BrowserEngine.swift` — движок: вкладки, WKWebView, история, закладки, загрузки, настройки;
- `Klever/Models.swift`, `Klever/KleverTheme.swift` — модели, поисковики и темы;
- `Klever/WebContainerView.swift` — мост SwiftUI ↔ WKWebView;
- `Klever/RootView.swift` — главный экран и нижняя панель;
- `Klever/StartPageView.swift` — стартовая страница;
- `Klever/OnboardingView.swift`, `Klever/AppleSignIn.swift` — мастер первого запуска (поисковики, аккаунты, тема) и нативный Sign in with Apple;
- `Klever/LiquidGlass.swift`, `Klever/LiquidGlass.metal` — Liquid Glass и шейдер преломления;
- `Klever/AddressOverlayView.swift` — поиск/адресная строка и меню;
- `Klever/TabsView.swift`, `Klever/LibraryView.swift`, `Klever/SettingsView.swift` — вкладки, библиотека, настройки;
- `project.yml` — спецификация XcodeGen; `Klever/Info.plist` — разрешения и ATS.

## Лицензия

GNU General Public License v3.0 (см. `LICENSE`), как и у оригинального Клевера. Copyright (C) 2026 swagraver-max.
