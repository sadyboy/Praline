import SwiftUI

enum AppInfo {
    /// Change the app name in one place.
    static let name = "Praline"
    static let tagline = "Small sweet steps for body & mind"
}

// MARK: - Colors

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }

    static let cream = Color(hex: 0xFFF7EC)
    static let creamDeep = Color(hex: 0xF7E6D0)
    static let cocoa = Color(hex: 0x4A2E24)
    static let cocoaSoft = Color(hex: 0x8A6A5C)
    static let caramel = Color(hex: 0xE0913F)
    static let berry = Color(hex: 0xE85D7A)
    static let mintGreen = Color(hex: 0x4FBF9A)
    static let sky = Color(hex: 0x6FA8F2)
    static let lemon = Color(hex: 0xF7C548)
    static let lavender = Color(hex: 0x9F85E8)
    static let leaf = Color(hex: 0x7DBB5A)
}

// MARK: - Fonts

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Reusable modifiers

struct CardModifier: ViewModifier {
    var color: Color = .white
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(color)
                    .shadow(color: Color.cocoa.opacity(0.08), radius: 12, x: 0, y: 5)
            )
    }
}

extension View {
    func card(_ color: Color = .white, padding: CGFloat = 16) -> some View {
        modifier(CardModifier(color: color, padding: padding))
    }

    func screenBackground() -> some View {
        background(ScreenBackground())
    }
}

struct CandyButtonStyle: ButtonStyle {
    var color: Color = .berry
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(17, .bold))
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 22)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(color)
                    .shadow(color: color.opacity(0.45),
                            radius: configuration.isPressed ? 2 : 8,
                            x: 0,
                            y: configuration.isPressed ? 1 : 5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    var color: Color = .berry

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(15, .semibold))
            .foregroundColor(color)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(Capsule().fill(color.opacity(0.14)))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Color.cream
            SprinkleField(seed: 7, count: 46)
                .opacity(0.28)
        }
        .ignoresSafeArea()
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.rounded(20, .bold))
                .foregroundColor(.cocoa)
            if let subtitle {
                Text(subtitle)
                    .font(.rounded(13))
                    .foregroundColor(.cocoaSoft)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatPill: View {
    let icon: String
    let value: String
    var color: Color = .caramel

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
            Text(value)
                .font(.rounded(15, .bold))
                .monospacedDigit()
        }
        .foregroundColor(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(color.opacity(0.15)))
    }
}

struct ProgressBar: View {
    var value: Double
    var color: Color = .berry
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.18))
                Capsule()
                    .fill(color)
                    .frame(width: max(height, geo.size.width * CGFloat(min(1, max(0, value)))))
            }
        }
        .frame(height: height)
    }
}

struct IconBadge: View {
    let icon: String
    var color: Color
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .fill(color.opacity(0.18))
            Image(systemName: icon)
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}
