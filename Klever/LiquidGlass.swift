import SwiftUI

struct LiquidGlassStyle {
    let enabled: Bool
    let intensity: Double
    let glow: Double
    let theme: KleverTheme
}

// MARK: - Tactile press style

struct LiquidGlassPressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.93

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(
                .spring(response: 0.45, dampingFraction: 0.72, blendDuration: 0.2),
                value: configuration.isPressed
            )
    }
}

// MARK: - Liquid Glass modifier

extension View {
    @ViewBuilder
    func kleverGlass(_ glass: LiquidGlassStyle, cornerRadius: CGFloat, touchPoint: UnitPoint? = nil) -> some View {
        if glass.enabled {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                self.glassEffect(
                    .regular
                        .tint(glass.theme.accent.opacity(0.03 + 0.10 * glass.intensity))
                        .interactive(true),
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            AngularGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(0.92),
                                    Color.white.opacity(0.18),
                                    glass.theme.accent.opacity(0.65),
                                    Color.white.opacity(0.12),
                                    Color.white.opacity(0.72),
                                    Color.white.opacity(0.92)
                                ]),
                                center: .center,
                                angle: .degrees(-45)
                            ),
                            lineWidth: 1.6
                        )
                        .allowsHitTesting(false)
                )
                .shadow(color: .black.opacity(0.38), radius: 20, x: 0, y: 10)
                .shadow(
                    color: glass.theme.accent.opacity(0.14 + 0.30 * glass.glow),
                    radius: 16 + 20 * glass.glow,
                    x: 0,
                    y: 6
                )
            } else {
                self.background(
                    LiquidGlassFallbackBackground(
                        glass: glass,
                        cornerRadius: cornerRadius,
                        touchPoint: touchPoint
                    )
                )
            }
            #else
            self.background(
                LiquidGlassFallbackBackground(
                    glass: glass,
                    cornerRadius: cornerRadius,
                    touchPoint: touchPoint
                )
            )
            #endif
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

// MARK: - Custom Liquid Glass fallback (iOS 16 – 25)

struct LiquidGlassFallbackBackground: View {
    let glass: LiquidGlassStyle
    let cornerRadius: CGFloat
    var touchPoint: UnitPoint? = nil

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        GeometryReader { geo in
            glassContent
                .frame(width: geo.size.width, height: geo.size.height)
                .clipShape(shape)
                .modifier(
                    LiquidGlassRefraction(
                        size: geo.size,
                        strength: 0.8 + glass.intensity * 0.9
                    )
                )
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.45), radius: 22, x: 0, y: 12)
        .shadow(
            color: glass.theme.accent.opacity(0.16 + 0.30 * glass.glow),
            radius: 16 + 22 * glass.glow,
            x: 0,
            y: 8
        )
    }

    @ViewBuilder
    private var glassContent: some View {
        ZStack {
            shape.fill(.ultraThinMaterial)

            shape.fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.08 + 0.10 * glass.intensity),
                        glass.theme.accent.opacity(0.03 + 0.05 * glass.intensity),
                        Color.white.opacity(0.01)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            shape.fill(
                LinearGradient(
                    colors: [
                        Color.clear,
                        glass.theme.accent.opacity(0.06 + 0.08 * glass.intensity),
                        Color.white.opacity(0.06 + 0.08 * glass.intensity)
                    ],
                    startPoint: .center,
                    endPoint: .bottomTrailing
                )
            )

            shape.fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.18 + 0.14 * glass.intensity),
                        Color.white.opacity(0.02),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .blur(radius: 0.6)

            if let touchPoint = touchPoint {
                shape
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.65 + 0.25 * glass.intensity),
                                glass.theme.accent.opacity(0.28),
                                Color.clear
                            ],
                            center: touchPoint,
                            startRadius: 0,
                            endRadius: 120
                        )
                    )
                    .blendMode(.plusLighter)
            }

            shape
                .strokeBorder(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.92 + 0.08 * glass.intensity),
                            Color.white.opacity(0.22),
                            glass.theme.accent.opacity(0.70),
                            Color.white.opacity(0.14),
                            Color.white.opacity(0.72),
                            Color.white.opacity(0.92 + 0.08 * glass.intensity)
                        ]),
                        center: .center,
                        angle: .degrees(-45)
                    ),
                    lineWidth: 2.0
                )
                .padding(0.5)
                .shadow(color: Color.white.opacity(0.35), radius: 2, x: 0, y: 0)

            shape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.70 + 0.25 * glass.intensity),
                            Color.white.opacity(0.0),
                            Color.white.opacity(0.0),
                            Color.white.opacity(0.22)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1.0
                )
                .padding(1.8)
                .blur(radius: 0.4)
        }
    }
}

private struct LiquidGlassRefraction: ViewModifier {
    let size: CGSize
    let strength: Double

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), size.width > 1, size.height > 1 {
            content.layerEffect(
                ShaderLibrary.kleverGlassRefraction(
                    .float2(Float(size.width), Float(size.height)),
                    .float(Float(strength))
                ),
                maxSampleOffset: CGSize(width: 32, height: 32)
            )
        } else {
            content
        }
    }
}

#if DEBUG
private let previewGlass = LiquidGlassStyle(enabled: true, intensity: 0.65, glow: 0.6, theme: .violet)

#Preview("Liquid Glass Dock") {
    ZStack {
        LinearGradient(
            colors: [Color(hex: 0xFF5F8F), Color(hex: 0x7C5CFF), Color(hex: 0x2F8FFF)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        Circle()
            .fill(Color(hex: 0xFFCC66))
            .frame(width: 260, height: 260)
            .blur(radius: 6)
            .offset(x: -120, y: -190)
        Circle()
            .fill(Color(hex: 0x3CE39A))
            .frame(width: 230, height: 230)
            .blur(radius: 6)
            .offset(x: 130, y: 210)
        Text("Клевер")
            .font(.system(size: 64, weight: .black, design: .rounded))
            .foregroundColor(.white.opacity(0.35))
            .offset(y: -50)

        HStack(spacing: 10) {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 46, height: 46)
                .kleverGlass(previewGlass, cornerRadius: 15)
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                Text("klever.app")
            }
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .frame(height: 46)
            .frame(maxWidth: 190)
            .kleverGlass(previewGlass, cornerRadius: 23)
            Text("(ПК)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 48, height: 46)
                .kleverGlass(previewGlass, cornerRadius: 15)
        }
        .padding(8)
        .kleverGlass(previewGlass, cornerRadius: 30)
        .padding(.horizontal, 18)
        .offset(y: 260)
    }
}
#endif
