import SwiftUI

enum ThemeColor: String, CaseIterable, Codable {
    // Preserve the stored values so existing appearance preferences continue to decode.
    case purple = "Purple"
    case orange = "Orange"
    case magenta = "Magenta"
    case yellow = "Yellow"
    case lightBlue = "Light Blue"
    case neutral = "Neutral"

    var displayName: String {
        switch self {
        case .purple: "Graphite"
        case .orange: "Charcoal"
        case .magenta: "Slate"
        case .yellow: "Silver"
        case .lightBlue: "Ash"
        case .neutral: "Neutral"
        }
    }

    func color(in scheme: ColorScheme) -> Color {
        let levels: (light: Double, dark: Double) = switch self {
        case .purple: (0.22, 0.93)
        case .orange: (0.28, 0.87)
        case .magenta: (0.33, 0.81)
        case .yellow: (0.45, 0.63)
        case .lightBlue: (0.41, 0.69)
        case .neutral: (0.38, 0.75)
        }
        return Color(white: scheme == .dark ? levels.dark : levels.light)
    }

    func textOnAccent(in scheme: ColorScheme) -> Color {
        scheme == .dark ? .black : .white
    }
}
