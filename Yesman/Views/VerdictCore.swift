import SwiftUI

/// A fixed black canvas with slow liquid blobs drifting independently behind the UI.
struct LiquidBackground: View {
    var tint: OrbTint

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let particles = Particle.make(110)

    var body: some View {
        Group {
            if reduceMotion {
                scene(time: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    scene(time: context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func scene(time: Double) -> some View {
        GeometryReader { geometry in
            let w = geometry.size.width
            let h = geometry.size.height
            ZStack {
                blob(tint.glow, size: w * 1.05,
                     x: w * 0.50 + 24 * sin(time * 0.14),
                     y: h * 0.36 + 130 * sin(time * 0.14),
                     opacity: 0.60)
                blob(tint.a, size: w * 0.95,
                     x: w * 0.50 + 130 * cos(time * 0.12),
                     y: h * 0.50 + 100 * sin(time * 0.12),
                     opacity: 0.55)
                blob(tint.b, size: w * 1.25,
                     x: w * 0.26 + 90 * cos(time * 0.09),
                     y: h * 0.64 + 80 * sin(time * 0.11),
                     opacity: 0.45)
                blob(tint.edge, size: w * 1.10,
                     x: w * 0.68 + 150 * sin(time * 0.10),
                     y: h * 0.28 + 60 * cos(time * 0.13),
                     opacity: 0.35)
                blob(tint.a, size: w * 1.55,
                     x: w * 0.50 + 80 * cos(time * 0.07),
                     y: h * 0.52 + 170 * sin(time * 0.08),
                     opacity: 0.30)

                Canvas { canvas, size in
                    for p in particles {
                        var y = p.y - CGFloat(time) * p.rise
                        y -= floor(y)
                        var x = p.x + p.drift * CGFloat(sin(time * p.wobble + p.phase))
                        x -= floor(x)

                        let color: Color
                        switch p.tone {
                        case 0: color = tint.edge
                        case 1: color = tint.glow
                        case 2: color = tint.a
                        default: color = tint.b
                        }

                        let twinkle = 0.75 + 0.25 * sin(time * p.twinkle + p.phase)
                        let rect = CGRect(
                            x: x * size.width - p.radius,
                            y: y * size.height - p.radius,
                            width: p.radius * 2,
                            height: p.radius * 2
                        )
                        canvas.fill(Path(ellipseIn: rect), with: .color(color.opacity(p.alpha * twinkle)))
                    }
                }
            }
        }
    }

    private func blob(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat, opacity: Double) -> some View {
        RadialGradient(
            colors: [color.opacity(opacity), color.opacity(opacity * 0.35), .clear],
            center: .center,
            startRadius: 0,
            endRadius: size * 0.5
        )
        .frame(width: size, height: size)
        .position(x: x, y: y)
        .blur(radius: size * 0.16)
        .blendMode(.screen)
    }
}

private struct Particle {
    var x: CGFloat
    var y: CGFloat
    var rise: CGFloat
    var drift: CGFloat
    var radius: CGFloat
    var alpha: Double
    var wobble: Double
    var phase: Double
    var twinkle: Double
    var tone: Int

    static func make(_ count: Int) -> [Particle] {
        var seed: UInt64 = 0x9E3779B97F4A7C15
        func rnd() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) & 0xFFFF) / CGFloat(0xFFFF)
        }

        return (0..<count).map { _ in
            Particle(
                x: rnd(),
                y: rnd(),
                rise: 0.003 + rnd() * 0.011,
                drift: 0.006 + rnd() * 0.024,
                radius: 0.5 + rnd() * 1.7,
                alpha: 0.12 + Double(rnd()) * 0.48,
                wobble: 0.12 + Double(rnd()) * 0.35,
                phase: Double(rnd()) * .pi * 2,
                twinkle: 0.5 + Double(rnd()) * 1.1,
                tone: Int(rnd() * 4)
            )
        }
    }
}
