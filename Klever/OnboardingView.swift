import SwiftUI
import UIKit
import AuthenticationServices

// MARK: - Account providers for quick sign-in

private enum AccountBrand {
    case google
    case yandex
    case microsoft
    case apple
}

private struct AccountProvider: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let url: String
    let brand: AccountBrand
    let tintHex: UInt32
}

private let accountProviders: [AccountProvider] = [
    AccountProvider(
        id: "google",
        title: "Google",
        subtitle: "Gmail, Диск, YouTube",
        url: "https://accounts.google.com/",
        brand: .google,
        tintHex: 0x4285F4
    ),
    AccountProvider(
        id: "yandex",
        title: "Яндекс",
        subtitle: "Почта, Диск, Музыка",
        url: "https://passport.yandex.ru/auth",
        brand: .yandex,
        tintHex: 0xFF3B36
    ),
    AccountProvider(
        id: "microsoft",
        title: "Microsoft",
        subtitle: "Outlook, Office, OneDrive",
        url: "https://login.live.com/",
        brand: .microsoft,
        tintHex: 0x0078D7
    ),
    AccountProvider(
        id: "apple",
        title: "Apple",
        subtitle: "Через Apple ID на этом iPhone",
        url: "https://www.icloud.com/",
        brand: .apple,
        tintHex: 0xA2AAAD
    )
]

// MARK: - Onboarding

struct OnboardingView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @State private var step: Int = 0
    @State private var logoVisible = false
    @State private var logoFloat = false
    @StateObject private var appleAuth = AppleSignInCoordinator()
    @AppStorage("kleverAppleUserID") private var appleUserID: String = ""
    @AppStorage("kleverAppleName") private var appleName: String = ""
    @AppStorage("kleverAppleEmail") private var appleEmail: String = ""
    @State private var appleSignedIn = false
    @State private var appleStatusText: String? = nil
    @State private var appleErrorText = ""
    @State private var showAppleError = false

    private let totalSteps = 5

    var body: some View {
        ZStack {
            OnboardingAurora(theme: theme)
                .ignoresSafeArea()

            VStack(spacing: 6) {
                topBar
                ZStack {
                    stepContent
                        .id(step)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .trailing)
                                    .combined(with: .opacity)
                                    .combined(with: .scale(scale: 0.96)),
                                removal: .move(edge: .leading)
                                    .combined(with: .opacity)
                                    .combined(with: .scale(scale: 0.96))
                            )
                        )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.72)) {
                logoVisible = true
            }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                logoFloat = true
            }
            restoreAppleSignIn()
        }
        .alert("Не удалось войти через Apple ID", isPresented: $showAppleError) {
            Button("Повторить") {
                startAppleSignIn()
            }
            Button("Открыть iCloud") {
                finish(signingIn: "https://www.icloud.com/")
            }
            Button("Закрыть", role: .cancel) {}
        } message: {
            Text(appleErrorText)
        }
    }

    // MARK: - Apple Sign in

    private func appleLabel() -> String {
        if !appleEmail.isEmpty { return appleEmail }
        if !appleName.isEmpty { return appleName }
        return ""
    }

    private func restoreAppleSignIn() {
        guard !appleUserID.isEmpty else { return }
        let label = appleLabel()
        appleSignedIn = true
        appleStatusText = label.isEmpty ? "Вы вошли через Apple ID" : "Вы вошли: \(label)"
        appleAuth.refreshCredentialState(userID: appleUserID) { state in
            if state == .revoked || state == .notFound {
                appleUserID = ""
                appleName = ""
                appleEmail = ""
                appleSignedIn = false
                appleStatusText = nil
            }
        }
    }

    private func startAppleSignIn() {
        if appleSignedIn {
            go(3)
            return
        }
        appleAuth.start { result in
            switch result {
            case .success(let account):
                if !account.userID.isEmpty { appleUserID = account.userID }
                if !account.name.isEmpty { appleName = account.name }
                if !account.email.isEmpty { appleEmail = account.email }
                appleSignedIn = true
                let label = appleLabel()
                appleStatusText = label.isEmpty ? "Вы вошли через Apple ID" : "Вы вошли: \(label)"
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            case .failure(let error):
                let authError = error as? ASAuthorizationError
                if authError?.code == .canceled {
                    return
                }
                appleErrorText = "Системный вход Apple ID не сработал: \(error.localizedDescription). В неподписанной сборке iOS может блокировать Sign in with Apple. Попробуйте ещё раз или откройте страницу iCloud."
                showAppleError = true
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
        }
    }

    // MARK: Top bar

    private var topBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                if step > 0 {
                    Button {
                        go(step - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(theme.text)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(theme.card.opacity(0.85)))
                    }
                    .buttonStyle(LiquidGlassPressStyle())
                    .transition(.scale.combined(with: .opacity))
                }
                Text("Шаг \(step + 1) из \(totalSteps)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(theme.dim)
                Spacer()
                if step < totalSteps - 1 {
                    Button("Пропустить") {
                        finish()
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.accent.opacity(0.15))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [theme.accent, theme.accent2],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(14, geo.size.width * CGFloat(step + 1) / CGFloat(totalSteps)))
                        .shadow(color: theme.accent.opacity(0.6), radius: 6, x: 0, y: 0)
                }
            }
            .frame(height: 5)
            .animation(.spring(response: 0.55, dampingFraction: 0.8), value: step)
        }
        .padding(.horizontal, 22)
        .padding(.top, 10)
    }

    // MARK: Step container

    private var stepContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                switch step {
                case 0:
                    welcomeStep
                case 1:
                    searchStep
                case 2:
                    accountsStep
                case 3:
                    appearanceStep
                default:
                    readyStep
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 10)
            .padding(.bottom, 30)
        }
    }

    private func go(_ next: Int) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
            step = max(0, min(totalSteps - 1, next))
        }
    }

    private func finish(signingIn urlString: String? = nil) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        engine.completeOnboarding(signingIn: urlString)
    }

    private func stepHeader(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(theme.text)
            Text(subtitle)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Step 1 — Welcome

    private var welcomeStep: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 8)
            animatedLogo
            Text("Клевер")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundColor(theme.text)
                .shadow(color: theme.accent.opacity(0.55), radius: 18, x: 0, y: 6)
                .opacity(logoVisible ? 1 : 0)
                .offset(y: logoVisible ? 0 : 18)
            Text("Браузер, который настраивается под вас:\nпоиск, аккаунты и любимые темы — за пару касаний.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(logoVisible ? 1 : 0)
                .offset(y: logoVisible ? 0 : 14)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    featureChip(icon: "magnifyingglass", text: "6 поисковиков")
                    featureChip(icon: "person.crop.circle", text: "Вход в аккаунты")
                    featureChip(icon: "paintpalette.fill", text: "24 темы")
                }
                .padding(.vertical, 2)
            }
            .opacity(logoVisible ? 1 : 0)
            .offset(y: logoVisible ? 0 : 12)
            Button("Начать") {
                go(1)
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(theme: theme))
            .padding(.top, 8)
            .opacity(logoVisible ? 1 : 0)
        }
        .padding(.horizontal, 4)
    }

    private var animatedLogo: some View {
        ZStack {
            Circle()
                .fill(theme.accent.opacity(0.22))
                .frame(width: 168, height: 168)
                .blur(radius: 26)
                .scaleEffect(logoFloat ? 1.12 : 0.9)
            Circle()
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            theme.accent,
                            theme.accent2,
                            Color.white.opacity(0.8),
                            theme.accent
                        ]),
                        center: .center
                    ),
                    lineWidth: 2.5
                )
                .frame(width: 132, height: 132)
                .rotationEffect(.degrees(logoFloat ? 360 : 0))
                .animation(.linear(duration: 9).repeatForever(autoreverses: false), value: logoFloat)
                .opacity(0.85)
            Circle()
                .stroke(theme.accent.opacity(0.25), lineWidth: 1)
                .frame(width: 164, height: 164)
                .scaleEffect(logoFloat ? 1.08 : 0.94)
                .opacity(logoFloat ? 0.3 : 0.8)
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 92, height: 92)
                .shadow(color: Color(hex: 0x3CE39A).opacity(0.45), radius: 22, x: 0, y: 8)
                .scaleEffect(logoVisible ? 1 : 0.55)
                .rotationEffect(.degrees(logoVisible ? 0 : -14))
        }
        .frame(width: 190, height: 190)
        .offset(y: logoFloat ? -5 : 5)
    }

    private func featureChip(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .foregroundColor(theme.text.opacity(0.9))
        .padding(.horizontal, 11)
        .frame(height: 30)
        .background(
            Capsule()
                .fill(theme.card.opacity(0.8))
                .overlay(Capsule().stroke(theme.accent.opacity(0.25), lineWidth: 1))
        )
    }

    // MARK: Step 2 — Search engine

    private var searchStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepHeader(
                title: "Как вам удобнее искать?",
                subtitle: "Выбор можно поменять в любой момент в настройках"
            )
            searchPreview
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                ForEach(SearchEngine.allCases.indices, id: \.self) { index in
                    let item = SearchEngine.allCases[index]
                    EngineCard(
                        item: item,
                        theme: theme,
                        selected: engine.settings.searchEngine == item,
                        badge: engineBadge(item, size: 38),
                        subtitle: engineSubtitle(item),
                        delay: Double(index) * 0.045,
                        onTap: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) {
                                engine.setSearchEngine(item)
                            }
                        }
                    )
                }
            }
            Button("Далее") {
                go(2)
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(theme: theme))
            .padding(.top, 4)
        }
    }

    private var searchPreview: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(theme.accent)
            ZStack(alignment: .leading) {
                Text("Поиск в \(engine.settings.searchEngine.title)")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.text)
                    .id(engine.settings.searchEngine)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .top).combined(with: .opacity)
                        )
                    )
            }
            .frame(height: 22, alignment: .leading)
            .clipped()
            Spacer(minLength: 0)
            Text("Поиск")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(theme.ink)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(theme.accent))
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .background(
            Capsule()
                .fill(theme.card.opacity(0.9))
                .overlay(Capsule().stroke(theme.accent.opacity(0.4), lineWidth: 1.2))
                .shadow(color: theme.accent.opacity(0.22), radius: 12, x: 0, y: 5)
        )
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: engine.settings.searchEngine)
    }

    @ViewBuilder
    private func engineBadge(_ item: SearchEngine, size: CGFloat) -> some View {
        switch item {
        case .google:
            Image("BrandGoogle")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        case .yandex:
            Image("BrandYandex")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        case .ddg:
            brandTile(letter: "D", colors: [Color(hex: 0xDE5833), Color(hex: 0xF4A340)], size: size)
        case .bing:
            brandTile(letter: "B", colors: [Color(hex: 0x00A4EF), Color(hex: 0x0078D4)], size: size)
        case .brave:
            brandTile(letter: "Br", colors: [Color(hex: 0xFB542B), Color(hex: 0xF58A25)], size: size)
        case .ecosia:
            brandTile(letter: "E", colors: [Color(hex: 0x2F8F46), Color(hex: 0x6CC24A)], size: size)
        }
    }

    private func brandTile(letter: String, colors: [Color], size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size, height: size)
            Text(letter)
                .font(.system(size: letter.count > 1 ? size * 0.36 : size * 0.5, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .minimumScaleFactor(0.6)
        }
    }

    private func engineSubtitle(_ item: SearchEngine) -> String {
        switch item {
        case .google: return "Умный поиск и сервисы Google"
        case .yandex: return "Русскоязычный поиск и Алиса"
        case .ddg: return "Приватный поиск без слежки"
        case .bing: return "Поиск Microsoft и ИИ-ответы"
        case .brave: return "Приватный поиск с ИИ-ответами"
        case .ecosia: return "Поиск, который сажает деревья"
        }
    }

    // MARK: Step 3 — Accounts

    private var accountsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepHeader(
                title: "Войдите в аккаунты",
                subtitle: "Для Google, Яндекса и Microsoft откроется страница входа. Apple войдёт через системный Apple ID на этом iPhone. Можно пропустить и войти позже."
            )
            VStack(spacing: 10) {
                ForEach(accountProviders.indices, id: \.self) { index in
                    let provider = accountProviders[index]
                    AccountCard(
                        provider: provider,
                        theme: theme,
                        delay: Double(index) * 0.06,
                        signedIn: provider.brand == .apple && appleSignedIn,
                        statusText: provider.brand == .apple ? appleStatusText : nil,
                        onSignIn: {
                            if provider.brand == .apple {
                                startAppleSignIn()
                            } else {
                                finish(signingIn: provider.url)
                            }
                        }
                    )
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(theme.accent)
                Text("Google, Яндекс и Microsoft входят на официальных сайтах, Apple — через системный лист Apple ID. Клевер не видит ваши пароли.")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
            Button(appleSignedIn ? "Продолжить" : "Позже") {
                go(3)
            }
            .buttonStyle(OnboardingSecondaryButtonStyle(theme: theme))
            .padding(.top, 2)
        }
    }

    // MARK: Step 4 — Appearance

    private var appearanceStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepHeader(
                title: "Выберите настроение",
                subtitle: "Тема и фон новой вкладки — всё можно изменить позже"
            )
            Text("Тема")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(theme.dim)
                .kerning(1.1)
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                spacing: 10
            ) {
                ForEach(KleverTheme.allCases) { item in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                            engine.setTheme(item)
                        }
                    } label: {
                        themeChip(item)
                    }
                    .buttonStyle(LiquidGlassPressStyle())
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
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                engine.setBackground(item)
                            }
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
                                    .scaleEffect(engine.settings.background == item ? 1.04 : 1.0)
                                Text(item.title)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(engine.settings.background == item ? theme.text : theme.dim)
                            }
                        }
                        .buttonStyle(LiquidGlassPressStyle())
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
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card.opacity(0.92)))
            Button("Далее") {
                go(4)
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(theme: theme))
            .padding(.top, 4)
        }
    }

    private func themeChip(_ item: KleverTheme) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(LinearGradient(colors: [item.accent, item.accent2], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 24, height: 24)
                .shadow(color: item.accent.opacity(0.5), radius: 5, x: 0, y: 2)
            Text(item.title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(theme.text)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(height: 46)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.card.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            item == engine.settings.theme ? theme.accent : theme.accent.opacity(0.15),
                            lineWidth: item == engine.settings.theme ? 2 : 1
                        )
                )
        )
        .scaleEffect(item == engine.settings.theme ? 1.03 : 1.0)
        .animation(.spring(response: 0.38, dampingFraction: 0.7), value: engine.settings.theme)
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

    // MARK: Step 5 — Ready

    private var readyStep: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 6)
            celebrationBadge
            Text("Всё готово!")
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(theme.text)
                .shadow(color: theme.accent.opacity(0.45), radius: 14, x: 0, y: 5)
            Text("Клевер настроен. Поиск — \(engine.settings.searchEngine.title), тема — \(engine.settings.theme.title). Войти в аккаунты можно в любой момент на стартовой странице.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(theme.dim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Начать пользоваться") {
                finish()
            }
            .buttonStyle(OnboardingPrimaryButtonStyle(theme: theme))
            .padding(.top, 8)
        }
        .padding(.horizontal, 4)
    }

    private var celebrationBadge: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { index in
                SparkleShape()
                    .fill(index.isMultiple(of: 2) ? theme.accent : theme.accent2)
                    .frame(width: 10 + CGFloat(index % 3) * 4, height: 10 + CGFloat(index % 3) * 4)
                    .offset(sparkleOffset(index, radius: logoFloat ? 104 : 56))
                    .opacity(logoFloat ? 0.15 : 0.95)
                    .rotationEffect(.degrees(logoFloat ? 180 : 0))
            }
            Image("KleverLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 92, height: 92)
                .shadow(color: Color(hex: 0x3CE39A).opacity(0.5), radius: 22, x: 0, y: 8)
                .scaleEffect(logoFloat ? 1.03 : 0.97)
        }
        .frame(width: 230, height: 230)
    }

    private func sparkleOffset(_ index: Int, radius: CGFloat) -> CGSize {
        let angle = Double(index) * .pi / 5
        return CGSize(width: CGFloat(cos(angle)) * radius, height: CGFloat(sin(angle)) * radius)
    }
}

// MARK: - Engine card

private struct EngineCard<Badge: View>: View {
    let item: SearchEngine
    let theme: KleverTheme
    let selected: Bool
    let badge: Badge
    let subtitle: String
    let delay: Double
    let onTap: () -> Void
    @State private var appeared = false

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    badge
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(theme.accent)
                        .scaleEffect(selected ? 1 : 0.01)
                        .opacity(selected ? 1 : 0)
                        .rotationEffect(.degrees(selected ? 0 : -40))
                        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: selected)
                }
                Text(item.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 120, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(theme.card.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                selected ? theme.accent : theme.accent.opacity(0.14),
                                lineWidth: selected ? 2 : 1
                            )
                    )
                    .shadow(color: theme.accent.opacity(selected ? 0.35 : 0), radius: 14, x: 0, y: 6)
            )
            .scaleEffect(selected ? 1.02 : 1.0)
            .animation(.spring(response: 0.42, dampingFraction: 0.68), value: selected)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 18)
        }
        .buttonStyle(LiquidGlassPressStyle())
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(delay)) {
                appeared = true
            }
        }
    }
}

// MARK: - Account card

private struct AccountCard: View {
    let provider: AccountProvider
    let theme: KleverTheme
    let delay: Double
    var signedIn: Bool = false
    var statusText: String? = nil
    let onSignIn: () -> Void
    @State private var appeared = false

    var body: some View {
        HStack(spacing: 12) {
            brandBadge
                .overlay(alignment: .bottomTrailing) {
                    if signedIn {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Color(hex: 0x3CE39A))
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(provider.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(theme.text)
                Text(provider.subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(theme.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let statusText = statusText {
                    Text(statusText)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(theme.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            Spacer(minLength: 0)
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onSignIn()
            } label: {
                HStack(spacing: 4) {
                    Text(signedIn ? "Далее" : "Войти")
                    Image(systemName: signedIn ? "checkmark" : "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(theme.ink)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [theme.accent, theme.accent2],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: theme.accent.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(LiquidGlassPressStyle())
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(theme.card.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(hex: provider.tintHex).opacity(0.65),
                                    theme.accent.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color(hex: provider.tintHex).opacity(0.2), radius: 12, x: 0, y: 5)
        )
        .opacity(appeared ? 1 : 0)
        .offset(x: appeared ? 0 : 26)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: signedIn)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: statusText)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(delay)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private var brandBadge: some View {
        switch provider.brand {
        case .google:
            Image("BrandGoogle")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 44, height: 44)
        case .yandex:
            Image("BrandYandex")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 44, height: 44)
        case .microsoft:
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: 0x101827).opacity(0.9))
                    .frame(width: 44, height: 44)
                MicrosoftMark()
                    .frame(width: 24, height: 24)
            }
        case .apple:
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: "apple.logo")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.white)
            }
        }
    }
}

private struct MicrosoftMark: View {
    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Rectangle().fill(Color(hex: 0xF25022)).frame(width: 11, height: 11)
                Rectangle().fill(Color(hex: 0x7FBA00)).frame(width: 11, height: 11)
            }
            HStack(spacing: 2) {
                Rectangle().fill(Color(hex: 0x00A4EF)).frame(width: 11, height: 11)
                Rectangle().fill(Color(hex: 0xFFB900)).frame(width: 11, height: 11)
            }
        }
    }
}

// MARK: - Sparkle shape

private struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let inner = r * 0.32
        for i in 0..<8 {
            let angle = Double(i) * .pi / 4 - .pi / 2
            let radius = i.isMultiple(of: 2) ? r : inner
            let point = CGPoint(
                x: c.x + CGFloat(cos(angle)) * radius,
                y: c.y + CGFloat(sin(angle)) * radius
            )
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Button styles

private struct OnboardingPrimaryButtonStyle: ButtonStyle {
    let theme: KleverTheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundColor(theme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [theme.accent, theme.accent2],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.35), lineWidth: 1)
            )
            .shadow(
                color: theme.accent.opacity(configuration.isPressed ? 0.2 : 0.45),
                radius: configuration.isPressed ? 8 : 16,
                x: 0,
                y: configuration.isPressed ? 3 : 8
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

private struct OnboardingSecondaryButtonStyle: ButtonStyle {
    let theme: KleverTheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.card.opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.accent.opacity(0.28), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Animated aurora background

private struct OnboardingAurora: View {
    let theme: KleverTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                theme.background
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    ZStack {
                        Circle()
                            .fill(theme.accent.opacity(0.5))
                            .frame(width: w * 0.95, height: w * 0.95)
                            .blur(radius: 70)
                            .offset(
                                x: CGFloat(sin(t * 0.32)) * w * 0.22 - w * 0.22,
                                y: CGFloat(cos(t * 0.26)) * h * 0.10 - h * 0.30
                            )
                        Circle()
                            .fill(theme.accent2.opacity(0.55))
                            .frame(width: w * 0.95, height: w * 0.95)
                            .blur(radius: 80)
                            .offset(
                                x: CGFloat(cos(t * 0.28)) * w * 0.24 + w * 0.20,
                                y: CGFloat(sin(t * 0.31)) * h * 0.10 + h * 0.22
                            )
                        Circle()
                            .fill(Color(hex: 0xFF5F8F).opacity(0.24))
                            .frame(width: w * 0.65, height: w * 0.65)
                            .blur(radius: 64)
                            .offset(
                                x: CGFloat(sin(t * 0.42 + 1.1)) * w * 0.30,
                                y: CGFloat(cos(t * 0.37 + 0.4)) * h * 0.26
                            )
                    }
                    .frame(width: w, height: h)
                }
                KleverBackgroundView(theme: theme)
                    .opacity(0.3)
            }
        }
    }
}
