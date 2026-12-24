import SwiftUI
import UIKit

struct KleverBackgroundView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme

    private var style: BackgroundStyle {
        engine.settings.background
    }

    private var customImageURL: URL? {
        let name = engine.settings.customBackgroundFile
        guard !name.isEmpty else { return nil }
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private var customRemoteURL: URL? {
        let link = engine.settings.customBackgroundLink.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !link.isEmpty else { return nil }
        return URL(string: link)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                switch style {
                case .gradient:
                    GradientGlowBackground(theme: theme, size: geo.size)
                case .mountains:
                    MountainsBackground(theme: theme, size: geo.size)
                case .sakura:
                    SakuraBackground(theme: theme, size: geo.size)
                case .blossom:
                    BlossomBackground(theme: theme, size: geo.size)
                case .minecraft:
                    MinecraftBackground(size: geo.size)
                case .custom:
                    CustomBackground(size: geo.size, imageURL: customImageURL, remoteURL: customRemoteURL)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .clipped()
        .allowsHitTesting(false)
    }
}

private struct CustomBackground: View {
    let size: CGSize
    let imageURL: URL?
    let remoteURL: URL?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x0B0814), Color(hex: 0x1A1030)],
                startPoint: .top,
                endPoint: .bottom
            )
            if let imageURL = imageURL, let uiImage = UIImage(contentsOfFile: imageURL.path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
            } else if let remoteURL = remoteURL {
                AsyncImage(url: remoteURL) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: size.width, height: size.height)
                            .clipped()
                    }
                }
            }
            Color.black.opacity(0.28)
        }
    }
}

private struct GradientGlowBackground: View {
    let theme: KleverTheme
    let size: CGSize

    var body: some View {
        ZStack {
            Circle()
                .fill(theme.accent.opacity(0.16))
                .frame(width: min(size.width, 420), height: min(size.width, 420))
                .blur(radius: 90)
                .offset(x: size.width * 0.22, y: -size.height * 0.28)
            Circle()
                .fill(theme.accent2.opacity(0.14))
                .frame(width: min(size.width, 380), height: min(size.width, 380))
                .blur(radius: 100)
                .offset(x: -size.width * 0.25, y: size.height * 0.3)
        }
    }
}

private struct MountainShape: Shape {
    let shift: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: rect.width * 0.16, y: rect.height * (0.55 + shift * 0.1)))
        path.addLine(to: CGPoint(x: rect.width * 0.38, y: rect.height * (0.18 + shift * 0.2)))
        path.addLine(to: CGPoint(x: rect.width * 0.55, y: rect.height * (0.58 + shift * 0.1)))
        path.addLine(to: CGPoint(x: rect.width * 0.74, y: rect.height * (0.30 + shift * 0.15)))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height * 0.72))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

private struct MountainsBackground: View {
    let theme: KleverTheme
    let size: CGSize

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(hex: 0x0A1024), Color(hex: 0x1A1B3A), theme.accent2.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(Color(hex: 0xF2E9FF).opacity(0.75))
                .frame(width: 46, height: 46)
                .blur(radius: 2)
                .offset(x: size.width * 0.26, y: -size.height * 0.3)
            ForEach(0..<16, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(0.35 + Double(index % 3) * 0.18))
                    .frame(width: CGFloat(2 + (index % 3)), height: CGFloat(2 + (index % 3)))
                    .position(
                        x: size.width * CGFloat((index * 37) % 100) / 100,
                        y: size.height * CGFloat((index * 23) % 45) / 100
                    )
            }
            MountainShape(shift: 0.35)
                .fill(
                    LinearGradient(
                        colors: [theme.accent2.opacity(0.55), Color(hex: 0x0C0A1E)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: size.height * 0.5)
            MountainShape(shift: 0.0)
                .fill(
                    LinearGradient(
                        colors: [theme.accent.opacity(0.55), Color(hex: 0x080614)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: size.height * 0.36)
        }
    }
}

private struct PetalShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct SakuraBackground: View {
    let theme: KleverTheme
    let size: CGSize

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x1A0F1E), Color(hex: 0x3A1626), Color(hex: 0x7A2E45).opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(Color(hex: 0xFF8FA8).opacity(0.22))
                .frame(width: size.width * 0.9, height: size.width * 0.9)
                .blur(radius: 90)
                .offset(x: size.width * 0.2, y: -size.height * 0.25)
            Circle()
                .fill(Color(hex: 0xFFB7C5).opacity(0.16))
                .frame(width: size.width * 0.7, height: size.width * 0.7)
                .blur(radius: 80)
                .offset(x: -size.width * 0.25, y: size.height * 0.25)
            ForEach(0..<18, id: \.self) { index in
                PetalShape()
                    .fill(Color(hex: 0xFFC2D1).opacity(0.35 + Double(index % 4) * 0.12))
                    .frame(width: 10 + CGFloat(index % 3) * 4, height: 7 + CGFloat(index % 2) * 3)
                    .rotationEffect(.degrees(Double((index * 47) % 360)))
                    .position(
                        x: size.width * CGFloat((index * 41 + 7) % 100) / 100,
                        y: size.height * CGFloat((index * 29 + 5) % 90) / 100
                    )
            }
        }
    }
}

private struct BlossomBackground: View {
    let theme: KleverTheme
    let size: CGSize

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.background, theme.accent2.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(theme.accent.opacity(0.3))
                .frame(width: size.width * 0.95, height: size.width * 0.95)
                .blur(radius: 95)
                .offset(x: size.width * 0.25, y: -size.height * 0.3)
            Circle()
                .fill(Color(hex: 0xFF9EC4).opacity(0.2))
                .frame(width: size.width * 0.8, height: size.width * 0.8)
                .blur(radius: 90)
                .offset(x: -size.width * 0.25, y: size.height * 0.28)
            ForEach(0..<20, id: \.self) { index in
                Circle()
                    .fill(Color(hex: 0xFFD1E3).opacity(0.25 + Double(index % 3) * 0.15))
                    .frame(width: 6 + CGFloat(index % 4) * 3, height: 6 + CGFloat(index % 4) * 3)
                    .position(
                        x: size.width * CGFloat((index * 43 + 11) % 100) / 100,
                        y: size.height * CGFloat((index * 31 + 9) % 95) / 100
                    )
            }
        }
    }
}

private struct MinecraftBackground: View {
    let size: CGSize

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x0E1A2B), Color(hex: 0x1B3B4A), Color(hex: 0x2F6B4F)],
                startPoint: .top,
                endPoint: .bottom
            )
            Canvas { context, canvasSize in
                let block = max(20, canvasSize.width / 14)
                let cols = Int(canvasSize.width / block) + 2
                let rows = Int(canvasSize.height / block) + 2
                let palette: [Color] = [
                    Color(hex: 0x2E7D32),
                    Color(hex: 0x388E3C),
                    Color(hex: 0x1B5E20),
                    Color(hex: 0x6D4C41),
                    Color(hex: 0x4E342E)
                ]
                let groundRows = 6
                for row in 0..<rows {
                    if row < rows - groundRows { continue }
                    for col in 0..<cols {
                        let seed = (row * 73 + col * 37 + row * col * 11) % 100
                        let color = palette[seed % palette.count]
                        let rect = CGRect(
                            x: CGFloat(col) * block,
                            y: CGFloat(row) * block,
                            width: block + 1,
                            height: block + 1
                        )
                        context.fill(Path(rect), with: .color(color.opacity(0.92)))
                    }
                }
                let sunSize = block * 2
                let sunRect = CGRect(
                    x: canvasSize.width - block * 4,
                    y: block * 2,
                    width: sunSize,
                    height: sunSize
                )
                context.fill(Path(sunRect), with: .color(Color(hex: 0xFFE082).opacity(0.85)))
            }
        }
    }
}
