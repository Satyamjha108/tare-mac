import SwiftUI

enum PocketTheme {
    static let background = Color(red: 0.04, green: 0.048, blue: 0.095)
    static let surface = Color(red: 0.08, green: 0.094, blue: 0.165)
    static let surfaceElevated = Color(red: 0.115, green: 0.135, blue: 0.225)
    static let border = Color.white.opacity(0.09)

    static let sky = Color(red: 0.22, green: 0.76, blue: 0.99)
    static let indigo = Color(red: 0.45, green: 0.39, blue: 0.99)
    static let amber = Color(red: 0.98, green: 0.74, blue: 0.25)
    static let coral = Color(red: 0.98, green: 0.43, blue: 0.45)
    static let slate = Color(red: 0.59, green: 0.66, blue: 0.78)

    static let accentGradient = LinearGradient(
        colors: [sky, indigo],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func color(for category: PocketCategory) -> Color {
        switch category {
        case .largeVideos: return sky
        case .screenshots: return indigo
        case .screenRecordings: return coral
        case .duplicateCandidates: return amber
        case .bursts: return Color(red: 0.40, green: 0.88, blue: 0.86)
        }
    }
}
