import SwiftUI

/// The centrepiece: the black glass bulb, edged by the current state light.
struct VerdictCore: View {
    var tint: OrbTint
    var isAsking: Bool = false
    var isRevealed: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geometry in
                let side = min(geometry.size.width, geometry.size.height)
                let core = side * 0.52
                ZStack {
                    if isRevealed { wash(side: side, time: time) }
                    bloom(core: core, time: time)
                    Image("NewBulb")
                        .resizable()
                        .scaledToFit()
                        .frame(width: side, height: side)
                        .scaleEffect(1 + 0.007 * sin(time * (isAsking ? 1.6 : 0.6)))
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .allowsHitTesting(false)
    }

    private func wash(side: CGFloat, time: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [tint.a, tint.glow.opacity(0.5), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: side * 0.78
                )
            )
            .frame(width: side * 1.5, height: side * 1.5)
            .blur(radius: side * 0.18)
            .scaleEffect(1 + 0.018 * sin(time * 0.5))
            .transition(.opacity.animation(.easeOut(duration: 0.5)))
    }

    private func bloom(core: CGFloat, time: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [tint.glow, tint.a, .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: core * 0.95
                )
            )
            .frame(width: core * 2, height: core * 2)
            .blur(radius: core * 0.16)
            .scaleEffect(1 + 0.022 * sin(time * 0.6))
            .opacity(isAsking ? 1 : 0.85)
    }
}
