import SwiftUI

// MARK: - Theme

enum Theme {
    // MARK: - Colors

    enum Colors {
        // Primary
        static let background = Color(hex: "0A0A0A")
        static let surface = Color(hex: "141414")
        static let surfaceElevated = Color(hex: "1C1C1C")

        // Text
        static let textPrimary = Color(hex: "FAFAFA")
        static let textSecondary = Color(hex: "A1A1A1")
        static let textTertiary = Color(hex: "525252")

        // Accent
        static let accent = Color(hex: "FFFFFF")
        static let accentSoft = Color(hex: "FFFFFF").opacity(0.12)

        // Semantic
        static let success = Color(hex: "22C55E")
        static let warning = Color(hex: "F59E0B")
        static let error = Color(hex: "EF4444")

        // Premium
        static let premium = Color(hex: "A855F7")
        static let premiumGlow = Color(hex: "A855F7").opacity(0.3)

        // Gradients
        static let shimmer = LinearGradient(
            colors: [
                Color.white.opacity(0),
                Color.white.opacity(0.1),
                Color.white.opacity(0)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // MARK: - Typography

    enum Typography {
        static let largeTitle = Font.system(size: 34, weight: .bold, design: .default)
        static let title = Font.system(size: 28, weight: .bold, design: .default)
        static let title2 = Font.system(size: 22, weight: .semibold, design: .default)
        static let title3 = Font.system(size: 20, weight: .semibold, design: .default)
        static let headline = Font.system(size: 17, weight: .semibold, design: .default)
        static let body = Font.system(size: 17, weight: .regular, design: .default)
        static let callout = Font.system(size: 16, weight: .regular, design: .default)
        static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        static let footnote = Font.system(size: 13, weight: .regular, design: .default)
        static let caption = Font.system(size: 12, weight: .regular, design: .default)
        static let caption2 = Font.system(size: 11, weight: .regular, design: .default)

        // Monospace for numbers/technical
        static let mono = Font.system(size: 14, weight: .medium, design: .monospaced)
    }

    // MARK: - Spacing

    enum Spacing {
        static let xxxs: CGFloat = 2
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let xxxl: CGFloat = 64
    }

    // MARK: - Radius

    enum Radius {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let full: CGFloat = 9999
    }

    // MARK: - Shadows

    enum Shadows {
        static let soft = Shadow(
            color: Color.black.opacity(0.15),
            radius: 8,
            x: 0,
            y: 4
        )

        static let medium = Shadow(
            color: Color.black.opacity(0.25),
            radius: 16,
            x: 0,
            y: 8
        )

        static let glow = Shadow(
            color: Colors.accent.opacity(0.2),
            radius: 20,
            x: 0,
            y: 0
        )
    }

    // MARK: - Animations

    enum Animations {
        static let quick = Animation.spring(duration: 0.25, bounce: 0.2)
        static let standard = Animation.spring(duration: 0.35, bounce: 0.25)
        static let smooth = Animation.spring(duration: 0.5, bounce: 0.2)
        static let slow = Animation.spring(duration: 0.7, bounce: 0.15)

        // Entrance
        static let enter = Animation.spring(duration: 0.6, bounce: 0.3)
        static let exit = Animation.spring(duration: 0.4, bounce: 0.1)

        // Continuous
        static let pulse = Animation.easeInOut(duration: 1.5).repeatForever(autoreverses: true)
        static let shimmer = Animation.linear(duration: 1.5).repeatForever(autoreverses: false)
    }

    // MARK: - Haptics

    enum Haptics {
        static func light() {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }

        static func medium() {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }

        static func heavy() {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }

        static func soft() {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }

        static func rigid() {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }

        static func success() {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }

        static func warning() {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }

        static func error() {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }

        static func selection() {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }
}

// MARK: - Shadow Struct

struct Shadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Extensions

extension View {
    func themeShadow(_ shadow: Shadow) -> some View {
        self.shadow(
            color: shadow.color,
            radius: shadow.radius,
            x: shadow.x,
            y: shadow.y
        )
    }
}
