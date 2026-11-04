import SwiftUI

/// The centrepiece: a quiet coloured bloom with three tilted orbital rings and
/// a light travelling along each one. Replaces the WebGL orb from the design
/// with something that reads as glass rather than as a blob.
struct VerdictCore: View {
    var tint: OrbTint
    var isAsking: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geometry in
                let side = min(geometry.size.width, geometry.size.height)
                let core = side * 0.52
                ZStack {
                    bloom(core: core, time: time)
                    lens(core: core)
                    ForEach(0..<3, id: \.self) { index in
                        ring(index: index, core: core, time: time)
                    }
                    Circle()
                        .fill(.white)
                        .frame(width: 3, height: 3)
                        .blur(radius: 0.8)
                        .overlay(
                            Circle()
                                .fill(.white.opacity(0.5))
                                .frame(width: 16, height: 16)
                                .blur(radius: 8)
                        )
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .allowsHitTesting(false)
    }

    private func bloom(core: CGFloat, time: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [tint.glow, tint.a, .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: core * 0.85
                )
            )
            .frame(width: core * 1.9, height: core * 1.9)
            .blur(radius: core * 0.13)
            .scaleEffect(1 + 0.025 * sin(time * 0.6))
    }

    private func lens(core: CGFloat) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [.white.opacity(0.14), .white.opacity(0.03), .clear],
                    center: UnitPoint(x: 0.34, y: 0.28),
                    startRadius: 0,
                    endRadius: core * 0.72
                )
            )
            .frame(width: core, height: core)
            .overlay(
                Circle().strokeBorder(.white.opacity(0.07), lineWidth: 0.5)
            )
    }

    private func ring(index: Int, core: CGFloat, time: Double) -> some View {
        let ratio = [0.40, 0.62, 0.82][index]
        let tilt = [22.0, -34.0, 8.0][index]
        let speed = [0.10, -0.065, 0.045][index]
        let phase = [0.0, 2.4, 4.6][index]
        let diameter = core * [1.15, 1.34, 1.56][index]
        let width = diameter * ratio
        let angle = time * speed * 2 * .pi + phase
        let bright = isAsking ? 0.9 : 0.55 - Double(index) * 0.12

        return ZStack {
            Ellipse()
                .strokeBorder(
                    AngularGradient(
                        colors: [
                            .clear,
                            tint.edge.opacity(bright),
                            .clear,
                            .white.opacity(bright * 0.25),
                            .clear,
                        ],
                        center: .center
                    ),
                    lineWidth: index == 0 ? 1 : 0.75
                )
            Circle()
                .fill(.white.opacity(index == 0 ? 0.9 : 0.55))
                .frame(width: index == 0 ? 2.6 : 1.8)
                .blur(radius: 0.4)
                .offset(
                    x: cos(angle) * width / 2,
                    y: sin(angle) * width * ratio / 2
                )
        }
        .frame(width: width, height: width * ratio)
        .rotationEffect(.degrees(tilt))
        .opacity([0.95, 0.7, 0.5][index])
    }
}
