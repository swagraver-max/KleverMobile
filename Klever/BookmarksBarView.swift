import SwiftUI

struct BookmarksBarView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme

    private var glass: LiquidGlassStyle {
        LiquidGlassStyle(
            enabled: engine.settings.liquidGlassEnabled,
            intensity: engine.settings.liquidGlassIntensity,
            glow: engine.settings.liquidGlassGlow,
            theme: theme
        )
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(engine.bookmarks) { bookmark in
                    Button {
                        open(bookmark)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(theme.accent)
                            Text(bookmark.displayTitle)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(theme.text)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .kleverGlass(glass, cornerRadius: 10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 3)
        }
    }

    private func open(_ bookmark: Bookmark) {
        guard let tab = engine.activeTab else { return }
        engine.navigate(tabID: tab.id, to: bookmark.url)
    }
}
