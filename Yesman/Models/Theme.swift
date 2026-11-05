import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The new core palette: pitch black canvas, gold light.
enum Gold {
    static let harvestOrange = Color(hex: 0xFF7B00)
    static let darkOrange = Color(hex: 0xFF8800)
    static let deepSaffron = Color(hex: 0xFF9500)
    static let amberGlow = Color(hex: 0xFFA200)
    static let orange = Color(hex: 0xFFAA00)
    static let amberFlame = Color(hex: 0xFFB700)
    static let schoolBusYellow = Color(hex: 0xFFC300)
    static let brightAmber = Color(hex: 0xFFD000)
    static let brightGold = Color(hex: 0xFFDD00)
    static let sunbeamYellow = Color(hex: 0xFFEA00)
}

enum Palette {
    static let yes = Color(red: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255)
    static let no = Color(red: 0xFF / 255, green: 0x45 / 255, blue: 0x3A / 255)
    static let maybe = Gold.brightGold

    static func band(_ band: Band) -> Color {
        switch band {
        case .yes: return yes
        case .no: return no
        case .maybe: return maybe
        }
    }
}

/// The state light that tints every glass edge, particle and glow.
struct OrbTint: Equatable {
    var a: Color
    var b: Color
    var glow: Color
    var edge: Color

    static let idle = OrbTint(
        a: Gold.deepSaffron.opacity(0.30),
        b: Gold.harvestOrange.opacity(0.22),
        glow: Gold.harvestOrange.opacity(0.40),
        edge: Gold.brightAmber.opacity(0.55)
    )
    static let asking = OrbTint(
        a: Gold.orange.opacity(0.36),
        b: Gold.deepSaffron.opacity(0.26),
        glow: Gold.darkOrange.opacity(0.48),
        edge: Gold.sunbeamYellow.opacity(0.65)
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
        a: Gold.brightGold.opacity(0.38),
        b: Gold.amberFlame.opacity(0.24),
        glow: Gold.schoolBusYellow.opacity(0.42),
        edge: Gold.sunbeamYellow.opacity(0.62)
    )
    static let oracle = OrbTint(
        a: Color(hex: 0xFF6FB0).opacity(0.40),
        b: Color(hex: 0xFF3D92).opacity(0.28),
        glow: Color(hex: 0xFF4D9D).opacity(0.50),
        edge: Color(hex: 0xFFC4E4).opacity(0.70)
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
    var tint: OrbTint = .neutral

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

    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let selectionGenerator = UISelectionFeedbackGenerator()

    static var enabled: Bool {
        get {
            let stored = UserDefaults.standard.object(forKey: key) as? Bool
            return stored ?? true
        }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func prepare() {
        guard enabled else { return }
        light.prepare()
        medium.prepare()
        heavy.prepare()
        soft.prepare()
        rigid.prepare()
        selectionGenerator.prepare()
    }

    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard enabled else { return }
        switch style {
        case .light: light.impactOccurred()
        case .medium: medium.impactOccurred()
        case .heavy: heavy.impactOccurred()
        case .soft: soft.impactOccurred()
        case .rigid: rigid.impactOccurred()
        @unknown default: light.impactOccurred()
        }
    }

    static func selection() {
        guard enabled else { return }
        selectionGenerator.selectionChanged()
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.tap(.light) }
            }
    }
}
