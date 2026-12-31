import SwiftUI
import AppKit
import TareCore

struct TareVisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

struct TareWindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.hasShadow = true
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct TareJewelIcon: View {
    let symbol: String
    let topColor: Color
    let bottomColor: Color
    var size: CGFloat = 24

    var body: some View {
        let radius = size * 0.27
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: [topColor, bottomColor], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.45), location: 0.0),
                            .init(color: .white.opacity(0.08), location: 0.5),
                            .init(color: .black.opacity(0.16), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.5
                )
            Image(systemName: symbol)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.22), radius: 1, x: 0, y: 0.5)
        }
        .frame(width: size, height: size)
        .shadow(color: bottomColor.opacity(0.30), radius: 3, x: 0, y: 1.5)
    }
}

enum TareTheme {
    static let background = Color.clear
    static let surface = Color.white.opacity(0.065)
    static let surfaceElevated = Color.white.opacity(0.115)
    static let border = Color.white.opacity(0.14)

    static let emerald = Color(red: 0.21, green: 0.86, blue: 0.52)
    static let cyan = Color(red: 0.25, green: 0.78, blue: 0.96)
    static let amber = Color(red: 0.98, green: 0.72, blue: 0.22)
    static let coral = Color(red: 0.98, green: 0.40, blue: 0.45)
    static let indigo = Color(red: 0.54, green: 0.53, blue: 0.98)
    static let violet = Color(red: 0.72, green: 0.48, blue: 0.99)
    static let slate = Color(red: 0.68, green: 0.72, blue: 0.78)

    static let accentGradient = LinearGradient(
        colors: [emerald, cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func color(for risk: RiskTier) -> Color {
        switch risk {
        case .safe: return emerald
        case .review: return amber
        case .protected: return slate
        }
    }

    static func color(for category: ScanCategory) -> Color {
        switch category {
        case .systemCaches: return cyan
        case .devCaches: return emerald
        case .projectArtifacts: return indigo
        case .aiModels: return violet
        case .vmsAndEmulators: return amber
        case .appLeftovers: return coral
        case .downloads: return slate
        }
    }

    static let lensPalette: [Color] = [
        cyan, emerald, indigo, violet, amber, coral,
        Color(red: 0.36, green: 0.88, blue: 0.82),
        Color(red: 0.96, green: 0.55, blue: 0.36),
        Color(red: 0.48, green: 0.72, blue: 0.99),
        slate
    ]
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(Color.white.opacity(0.07)))
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.24), location: 0.0),
                            .init(color: .white.opacity(0.06), location: 0.48),
                            .init(color: .white.opacity(0.11), location: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
            )
            .clipShape(shape)
            .shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 3)
    }
}

struct BadgePill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(
                Capsule()
                    .fill(color.opacity(0.16))
                    .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 0.5))
            )
    }
}

extension View {
    func tareClearWindowContainer() -> some View {
        Group {
            if #available(macOS 15.0, *) {
                self.containerBackground(.clear, for: .window)
            } else {
                self
            }
        }
    }
}
