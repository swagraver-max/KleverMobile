import SwiftUI

struct LiquidGlassStyle {
    let enabled: Bool
    let intensity: Double
    let glow: Double
    let theme: KleverTheme
}

extension View {
    @ViewBuilder
    func kleverGlass(_ glass: LiquidGlassStyle, cornerRadius: CGFloat) -> some View {
        if glass.enabled {
            self.background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.10 + 0.20 * glass.intensity),
                                    glass.theme.accent.opacity(0.06 + 0.18 * glass.intensity),
                                    Color.white.opacity(0.02 + 0.06 * glass.intensity)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.30 + 0.45 * glass.intensity),
                                    glass.theme.accent.opacity(0.30 + 0.45 * glass.glow),
                                    Color.white.opacity(0.05 + 0.10 * glass.intensity)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                }
                .compositingGroup()
                .shadow(
                    color: glass.theme.accent.opacity(0.10 + 0.35 * glass.glow),
                    radius: 8 + 18 * glass.glow,
                    x: 0,
                    y: 4
                )
                .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)
            )
        } else {
            self.background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(glass.theme.card.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(glass.theme.accent.opacity(0.28), lineWidth: 1)
                    )
            )
        }
    }
}
