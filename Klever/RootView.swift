import SwiftUI
import UIKit

enum KleverScreen: String, Identifiable {
    case address
    case tabs
    case library
    case settings

    var id: String { rawValue }
}

struct RootView: View {
    @EnvironmentObject var engine: BrowserEngine
    @State private var screen: KleverScreen?

    var body: some View {
        let theme = engine.settings.theme
        ZStack {
            theme.background.ignoresSafeArea()

            if engine.settings.desktopLayout {
                DesktopBrowserView(theme: theme, onOpenAddress: { open(.address) })
            } else if let tab = engine.activeTab {
                ZStack {
                    WebContainerView(
                        engine: engine,
                        tabID: tab.id,
                        bottomInset: engine.showsBookmarksBar ? 134 : 96
                    )
                    .opacity(tab.urlString.isEmpty ? 0 : 1)
                    .allowsHitTesting(!tab.urlString.isEmpty)

                    if tab.urlString.isEmpty {
                        StartPageView(theme: theme, onOpenTabs: { open(.tabs) }, onOpenSettings: { open(.settings) })
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .bottom) {
                    VStack(spacing: 2) {
                        if engine.showsBookmarksBar {
                            BookmarksBarView(theme: theme)
                        }
                        BottomDock(
                            theme: theme,
                            tab: tab,
                            onOpenAddress: { open(.address) },
                            onOpenTabs: { open(.tabs) }
                        )
                        .padding(.horizontal, 12)
                        .padding(.top, 2)
                        .padding(.bottom, 4)
                    }
                    .offset(y: engine.dockCollapsed ? 150 : 0)
                    .opacity(engine.dockCollapsed ? 0 : 1)
                    .allowsHitTesting(!engine.dockCollapsed)
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: engine.dockCollapsed)
                }
                .overlay(alignment: .top) {
                    if tab.isLoading && !tab.urlString.isEmpty {
                        ProgressView(value: max(0.02, min(1, tab.progress)))
                            .progressViewStyle(.linear)
                            .tint(theme.accent)
                            .frame(height: 2)
                    }
                }
            }

            if engine.isFindBarVisible {
                VStack {
                    FindBarView(theme: theme)
                        .padding(.horizontal, 14)
                        .padding(.top, 8)
                    Spacer(minLength: 0)
                }
                .zIndex(4)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if let screen = screen {
                Group {
                    switch screen {
                    case .address:
                        AddressOverlayView(theme: theme, screen: $screen)
                    case .tabs:
                        TabsView(theme: theme, screen: $screen)
                    case .library:
                        LibraryView(theme: theme, screen: $screen)
                    case .settings:
                        SettingsView(theme: theme, screen: $screen)
                    }
                }
                .modifier(OverlayPresenter(desktop: engine.settings.desktopLayout, theme: theme))
                .transition(overlayTransition)
                .zIndex(5)
            }

            if !engine.settings.hasCompletedOnboarding {
                OnboardingView(theme: theme)
                    .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.04).combined(with: .opacity)))
                    .zIndex(20)
            }
        }
        .background(keyboardShortcuts)
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.2), value: screen)
        .animation(.easeInOut(duration: 0.25), value: engine.settings.desktopLayout)
        .animation(.spring(response: 0.6, dampingFraction: 0.85), value: engine.settings.hasCompletedOnboarding)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.isFindBarVisible)
        .onAppear {
            OrientationController.update(desktop: engine.settings.desktopLayout, rotate: engine.settings.desktopLayout)
        }
        .onOpenURL { url in
            if let tab = engine.activeTab, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                engine.navigate(tabID: tab.id, to: url.absoluteString)
            }
        }
    }

    private var overlayTransition: AnyTransition {
        engine.settings.desktopLayout
            ? AnyTransition.opacity
            : AnyTransition.move(edge: .bottom).combined(with: .opacity)
    }

    @ViewBuilder
    private var keyboardShortcuts: some View {
        Group {
            Button("") { engine.newTab() }
                .keyboardShortcut("t", modifiers: .command)
            Button("") {
                if let id = engine.activeTab?.id { engine.closeTab(id) }
            }
            .keyboardShortcut("w", modifiers: .command)
            Button("") { open(.address) }
                .keyboardShortcut("l", modifiers: .command)
            Button("") { engine.reload() }
                .keyboardShortcut("r", modifiers: .command)
            Button("") { engine.changePageZoom(by: 0.1) }
                .keyboardShortcut("+", modifiers: .command)
            Button("") { engine.changePageZoom(by: -0.1) }
                .keyboardShortcut("-", modifiers: .command)
            Button("") { engine.resetPageZoom() }
                .keyboardShortcut("0", modifiers: .command)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
    }

    private func open(_ value: KleverScreen) {
        screen = value
    }
}

struct BottomDock: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    let tab: BrowserTab
    let onOpenAddress: () -> Void
    let onOpenTabs: () -> Void
    @State private var touchPoint: UnitPoint?
    @State private var dockSize: CGSize = .zero
    @State private var swipeDX: CGFloat = 0
    @State private var swipePreviewTitle: String = ""
    @State private var swipePreviewIcon: String = ""
    @State private var swipeArmed: Bool = false
    @State private var lastSwipeAt: Date = .distantPast

    private var glass: LiquidGlassStyle {
        LiquidGlassStyle(
            enabled: engine.settings.liquidGlassEnabled,
            intensity: engine.settings.liquidGlassIntensity,
            glow: engine.settings.liquidGlassGlow,
            theme: theme
        )
    }

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), glass.enabled {
            GlassEffectContainer(spacing: 6) {
                dockContent
            }
        } else {
            dockContent
        }
        #else
        dockContent
        #endif
    }

    private var dockContent: some View {
        HStack(spacing: 4) {
            backButton
            dockButton(systemName: "chevron.right", enabled: tab.canGoForward && !tab.urlString.isEmpty) {
                engine.goForward()
            }

            HStack(spacing: 0) {
                Button {
                    guard Date().timeIntervalSince(lastSwipeAt) > 0.35 else { return }
                    onOpenAddress()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: swipePreviewTitle.isEmpty ? (tab.urlString.isEmpty ? "magnifyingglass" : "lock.fill") : swipePreviewIcon)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(swipePreviewTitle.isEmpty && tab.urlString.isEmpty ? theme.dim : theme.accent)
                        Text(swipePreviewTitle.isEmpty ? addressLabel : swipePreviewTitle)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(swipePreviewTitle.isEmpty && tab.urlString.isEmpty ? theme.dim : theme.text)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(LiquidGlassPressStyle())

                Button {
                    guard Date().timeIntervalSince(lastSwipeAt) > 0.35 else { return }
                    if tab.urlString.isEmpty {
                        onOpenAddress()
                    } else {
                        engine.reload()
                    }
                } label: {
                    Image(systemName: reloadIcon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(tab.urlString.isEmpty ? theme.dim : theme.text)
                        .frame(width: 38, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(LiquidGlassPressStyle())
            }
            .kleverGlass(glass, cornerRadius: 22)
            .frame(maxWidth: .infinity)

            Button {
                guard Date().timeIntervalSince(lastSwipeAt) > 0.35 else { return }
                onOpenTabs()
            } label: {
                Text("\(engine.tabs.count)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(theme.accent)
                    .frame(width: 46, height: 44)
                    .kleverGlass(glass, cornerRadius: 14)
            }
            .buttonStyle(LiquidGlassPressStyle())
        }
        .padding(6)
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { dockSize = geo.size }
                    .onChange(of: geo.size) { newSize in dockSize = newSize }
            }
        )
        .kleverGlass(glass, cornerRadius: 30, touchPoint: touchPoint)
        .offset(x: swipeDX)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    guard dockSize.width > 0, dockSize.height > 0 else { return }
                    touchPoint = UnitPoint(
                        x: max(0, min(1, value.location.x / dockSize.width)),
                        y: max(0, min(1, value.location.y / dockSize.height))
                    )
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.72, blendDuration: 0.2)) {
                        touchPoint = nil
                    }
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 12, coordinateSpace: .local)
                .onChanged { value in
                    guard engine.tabs.count > 1 else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > abs(dy), abs(dx) > 6 else { return }
                    lastSwipeAt = Date()
                    let limit: CGFloat = 48
                    swipeDX = max(-limit, min(limit, dx * 0.32))
                    let offset = dx < 0 ? 1 : -1
                    if let next = adjacentTab(offset: offset) {
                        swipePreviewTitle = next.urlString.isEmpty ? next.displayTitle : (next.title.isEmpty ? next.host : next.title)
                        swipePreviewIcon = "arrow.left.arrow.right"
                    }
                    if abs(dx) > 54 && !swipeArmed {
                        swipeArmed = true
                        UISelectionFeedbackGenerator().selectionChanged()
                    } else if abs(dx) < 32 && swipeArmed {
                        swipeArmed = false
                    }
                }
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let predicted = value.predictedEndTranslation.width
                    let metric = abs(predicted) > abs(dx) ? predicted : dx
                    let horizontal = abs(dx) > abs(dy) * 1.3 || abs(predicted) > abs(dy) * 1.3
                    if engine.tabs.count > 1, horizontal, abs(dx) > 50 || abs(predicted) > 120 {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        engine.selectAdjacentTab(offset: metric < 0 ? 1 : -1)
                    }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.78, blendDuration: 0.2)) {
                        swipeDX = 0
                        swipePreviewTitle = ""
                        swipePreviewIcon = ""
                        swipeArmed = false
                    }
                }
        )
    }

    private func adjacentTab(offset: Int) -> BrowserTab? {
        guard engine.tabs.count > 1, let index = engine.tabs.firstIndex(where: { $0.id == tab.id }) else { return nil }
        let next = ((index + offset) % engine.tabs.count + engine.tabs.count) % engine.tabs.count
        return engine.tabs[next]
    }

    private var backButton: some View {
        let enabled = tab.canGoBack && !tab.urlString.isEmpty
        return Button {
            guard Date().timeIntervalSince(lastSwipeAt) > 0.35 else { return }
            engine.goBack()
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(enabled ? theme.accent : theme.dim.opacity(0.35))
                .frame(width: 34, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(LiquidGlassPressStyle())
        .disabled(!enabled)
        .contextMenu {
            let entries = engine.backHistoryEntries()
            if entries.isEmpty {
                Text("История назад пуста")
            } else {
                ForEach(entries) { entry in
                    Button {
                        engine.goBack(to: entry)
                    } label: {
                        Text(entry.title.isEmpty ? entry.url : entry.title)
                    }
                }
            }
        }
    }

    private func dockButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            guard Date().timeIntervalSince(lastSwipeAt) > 0.35 else { return }
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(enabled ? theme.accent : theme.dim.opacity(0.35))
                .frame(width: 34, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(LiquidGlassPressStyle())
        .disabled(!enabled)
    }

    private var addressLabel: String {
        if tab.urlString.isEmpty { return "Поиск или адрес" }
        if let url = URL(string: tab.urlString), let host = url.host {
            return host.replacingOccurrences(of: "www.", with: "")
        }
        return tab.urlString
    }

    private var reloadIcon: String {
        if tab.urlString.isEmpty { return "arrow.clockwise" }
        return tab.isLoading ? "xmark" : "arrow.clockwise"
    }
}

struct OverlayPresenter: ViewModifier {
    let desktop: Bool
    let theme: KleverTheme

    func body(content: Content) -> some View {
        if desktop {
            ZStack {
                Color.black.opacity(0.5).ignoresSafeArea()
                content
                    .frame(maxWidth: 820, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(theme.accent.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 26, x: 0, y: 12)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
            }
        } else {
            content
        }
    }
}
