import SwiftUI
import TareCore

enum TareTheme {
    static let background = Color(red: 0.055, green: 0.067, blue: 0.088)
    static let surface = Color(red: 0.09, green: 0.106, blue: 0.137)
    static let surfaceElevated = Color(red: 0.125, green: 0.145, blue: 0.184)
    static let border = Color.white.opacity(0.08)

    static let emerald = Color(red: 0.15, green: 0.85, blue: 0.62)
    static let cyan = Color(red: 0.22, green: 0.74, blue: 0.97)
    static let amber = Color(red: 0.98, green: 0.73, blue: 0.24)
    static let coral = Color(red: 0.97, green: 0.42, blue: 0.42)
    static let indigo = Color(red: 0.51, green: 0.55, blue: 0.97)
    static let slate = Color(red: 0.58, green: 0.64, blue: 0.72)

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
        case .aiModels: return Color(red: 0.76, green: 0.45, blue: 0.98)
        case .vmsAndEmulators: return amber
        case .appLeftovers: return coral
        case .downloads: return slate
        }
    }

    static let lensPalette: [Color] = [
        cyan,
        emerald,
        indigo,
        Color(red: 0.76, green: 0.45, blue: 0.98),
        amber,
        coral,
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
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(TareTheme.surface.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(TareTheme.border, lineWidth: 1)
                    )
            )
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
                    .fill(color.opacity(0.14))
                    .overlay(Capsule().stroke(color.opacity(0.28), lineWidth: 0.7))
            )
    }
}
