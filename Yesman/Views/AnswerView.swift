import SwiftUI

struct AnswerView: View {
    let session: Session
    var onAddContext: () -> Void
    var onAskAnother: () -> Void

    private var color: Color {
        if session.oraclePhrase != nil { return .white.opacity(0.92) }
        return Palette.band(session.band)
    }

    private var tint: OrbTint {
        if session.oraclePhrase != nil { return .oracle }
        switch session.band {
        case .yes: return .yes
        case .no: return .no
        case .maybe: return .maybe
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let phrase = session.oraclePhrase {
                Text(phrase.lowercased())
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            } else {
                Text(session.word)
                    .font(.system(size: 92, weight: .regular))
                    .tracking(-2)
                    .foregroundStyle(color)
                    .opacity(session.word == "maybe" ? 0.55 : 1)
            }

            Text(String(format: "%.2f", session.probability))
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.top, 8)

            if session.oraclePhrase == nil {
                HStack(spacing: 8) {
                    ForEach(Array(session.bars.prefix(3).enumerated()), id: \.offset) { _, value in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.04))
                            GeometryReader { geometry in
                                Capsule()
                                    .fill(color.opacity(0.4))
                                    .frame(width: geometry.size.width * min(max(value, 0), 1))
                            }
                        }
                        .frame(width: 60, height: 4)
                    }
                }
                .padding(.top, 10)
            }

            if session.word == "maybe" {
                Text("add a detail or two and I'll recompute")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.top, 32)

                Button(action: onAddContext) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Add more context")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(height: 48)
                    .padding(.horizontal, 24)
                    .glass(.button, radius: 24, tint: tint)
                    .orbGlow(.maybe, radius: 20)
                }
                .buttonStyle(PressScale())
                .padding(.top, 12)
            } else {
                Button(action: onAskAnother) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.turn.up.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Ask another")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(height: 44)
                    .padding(.horizontal, 24)
                    .glass(.button, radius: 22, tint: tint)
                }
                .buttonStyle(PressScale())
                .padding(.top, 40)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }
}
