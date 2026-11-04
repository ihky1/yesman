import SwiftUI

enum Palette {
    static let yes = Color(red: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255)
    static let no = Color(red: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255)
    static let maybe = Color(red: 0xFF / 255, green: 0xD6 / 255, blue: 0x0A / 255)

    static func band(_ band: Band) -> Color {
        switch band {
        case .yes: return yes
        case .no: return no
        case .maybe: return maybe
        }
    }
}

/// The orb bleeds a tint into every glass edge. One value per app state.
struct OrbTint: Equatable {
    var a: Color
    var b: Color
    var glow: Color
    var edge: Color

    static let idle = OrbTint(
        a: Color(red: 0.20, green: 0.71, blue: 1.0).opacity(0.32),
        b: Color(red: 0.89, green: 0.30, blue: 0.82).opacity(0.22),
        glow: Color(red: 0.20, green: 0.71, blue: 1.0).opacity(0.35),
        edge: Color(red: 0.55, green: 0.84, blue: 1.0).opacity(0.55)
    )
    static let asking = OrbTint(
        a: Color(red: 0.20, green: 0.71, blue: 1.0).opacity(0.45),
        b: Color(red: 1.0, green: 0.24, blue: 0.75).opacity(0.35),
        glow: Color(red: 0.20, green: 0.71, blue: 1.0).opacity(0.48),
        edge: Color(red: 0.63, green: 0.90, blue: 1.0).opacity(0.65)
    )
    static let yes = OrbTint(
        a: Palette.yes.opacity(0.40),
        b: Color(red: 0.34, green: 1.0, blue: 0.24).opacity(0.26),
        glow: Palette.yes.opacity(0.42),
        edge: Color(red: 0.34, green: 1.0, blue: 0.24).opacity(0.60)
    )
    static let no = OrbTint(
        a: Palette.no.opacity(0.40),
        b: Color(red: 1.0, green: 0.18, blue: 0.33).opacity(0.26),
        glow: Palette.no.opacity(0.42),
        edge: Color(red: 1.0, green: 0.37, blue: 0.33).opacity(0.60)
    )
    static let maybe = OrbTint(
        a: Palette.maybe.opacity(0.40),
        b: Color(red: 1.0, green: 0.66, blue: 0.0).opacity(0.26),
        glow: Palette.maybe.opacity(0.42),
        edge: Color(red: 1.0, green: 0.88, blue: 0.24).opacity(0.60)
    )
    static let oracle = OrbTint(
        a: Color(red: 0.69, green: 0.30, blue: 1.0).opacity(0.28),
        b: Color(red: 0.88, green: 0.34, blue: 0.99).opacity(0.26),
        glow: Color(red: 0.69, green: 0.30, blue: 1.0).opacity(0.30),
        edge: Color(red: 0.82, green: 0.55, blue: 1.0).opacity(0.60)
    )
    /// For surfaces outside the main screen: white glass, never idle blue.
    static let neutral = OrbTint(
        a: Color.white.opacity(0.025),
        b: .clear,
        glow: Color.white.opacity(0.08),
        edge: Color.white.opacity(0.18)
    )
}

enum GlassVariant {
    case surface, quiet, focused, button, pillActive
}

struct GlassBackground: View {
    var variant: GlassVariant = .surface
    var radius: CGFloat = 28
    var tint: OrbTint = .idle

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            shape.fill(.white.opacity(fill))
            shape.fill(
                LinearGradient(
                    colors: [.white.opacity(highlight), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            shape.fill(
                RadialGradient(
                    colors: [tint.a, .clear],
                    center: UnitPoint(x: 0.5, y: -0.2),
                    startRadius: 0,
                    endRadius: radius * 9
                )
            )
        }
        .overlay(
            shape.strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(strokeTop), .white.opacity(strokeBottom)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
    }

    private var fill: Double {
        switch variant {
        case .surface: return 0.045
        case .quiet: return 0.030
        case .focused: return 0.070
        case .button: return 0.065
        case .pillActive: return 0.120
        }
    }

    private var highlight: Double {
        switch variant {
        case .surface: return 0.12
        case .quiet: return 0.08
        case .focused: return 0.16
        case .button: return 0.18
        case .pillActive: return 0.18
        }
    }

    private var strokeTop: Double {
        switch variant {
        case .surface: return 0.22
        case .quiet: return 0.16
        case .focused: return 0.28
        case .button: return 0.28
        case .pillActive: return 0.32
        }
    }

    private var strokeBottom: Double {
        switch variant {
        case .surface: return 0.06
        case .quiet: return 0.05
        case .focused: return 0.08
        case .button: return 0.08
        case .pillActive: return 0.10
        }
    }
}

extension View {
    func glass(_ variant: GlassVariant = .surface, radius: CGFloat = 28, tint: OrbTint = .idle) -> some View {
        background(GlassBackground(variant: variant, radius: radius, tint: tint))
    }

    /// The soft outer glow the design puts on focused fields and primary buttons.
    func orbGlow(_ tint: OrbTint, radius: CGFloat = 18) -> some View {
        shadow(color: tint.glow, radius: radius, y: 4)
    }
}

enum Haptics {
    private static let key = "yesman.haptics"

    static var enabled: Bool {
        get {
            let stored = UserDefaults.standard.object(forKey: key) as? Bool
            return stored ?? true
        }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .soft) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
