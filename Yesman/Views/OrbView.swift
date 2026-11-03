import SwiftUI

/// A softer, SwiftUI take on the WebGL orb from the design: three drifting
/// radial blobs whose colors come from the current state. Decorative only —
/// swap it for a Metal shader when the look matters more than the code.
struct OrbView: View {
    var tint: OrbTint
    var speed: Double = 1

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let time = context.date.timeIntervalSinceReferenceDate * speed
            Canvas { graphics, size in
                let width = size.width
                let height = size.height
                let center = CGPoint(x: width / 2, y: height / 2)
                let radius = width * 0.32
                graphics.addFilter(.blur(radius: width * 0.09))

                func blob(_ color: Color, dx: Double, dy: Double, scale: Double, phase: Double) {
                    let x = center.x + CGFloat(cos(time * 0.45 + phase) * dx * width)
                    let y = center.y + CGFloat(sin(time * 0.38 + phase) * dy * height)
                    let r = radius * scale
                    let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                    graphics.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [color, color.opacity(0)]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0,
                            endRadius: r
                        )
                    )
                }

                blob(tint.a, dx: 0.10, dy: 0.08, scale: 1.0, phase: 0)
                blob(tint.b, dx: 0.14, dy: 0.14, scale: 0.8, phase: 2.1)
                blob(tint.a, dx: 0.05, dy: 0.04, scale: 1.3, phase: 4.2)
            }
            .blendMode(.plusLighter)
        }
        .allowsHitTesting(false)
    }
}
