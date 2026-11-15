import SwiftUI

struct AnswerView: View {
    let session: Session
    var onAddContext: () -> Void
    var onAskAnother: () -> Void

    private var color: Color {
        if session.oraclePhrase != nil { return .white.opacity(0.92) }
        return Palette.band(session.band)
    }

    private var whyRows: [BarDisplay] {
        Taxonomy.displayBars(kind: session.kind, names: session.barNames, values: session.bars)
    }

    private var topic: String? {
        guard session.oraclePhrase == nil, let kind = session.kind else { return nil }
        return Taxonomy.kindLabels[kind]
    }

    var body: some View {
        VStack(spacing: 0) {
            if let phrase = session.oraclePhrase {
                Text(phrase.lowercased())
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(session.word)
                    .font(.system(size: 92, weight: .regular))
                    .tracking(-2)
                    .foregroundStyle(color)
                    .opacity(session.word == "maybe" ? 0.55 : 1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            Text(String(format: "%.2f", session.probability))
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.top, 8)

            if session.oraclePhrase == nil, !whyRows.isEmpty {
                whyBlock
            }

            if session.word == "maybe" {
                Text("add a detail or two and I'll recompute")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.top, 24)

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
                    .glass(.button, radius: 24, tint: .neutral)
                    .orbGlow(.neutral, radius: 20)
                    .contentShape(Rectangle())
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
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(height: 44)
                    .padding(.horizontal, 24)
                    .glass(.button, radius: 22, tint: .neutral)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .padding(.top, 28)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var whyBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)

            HStack(alignment: .firstTextBaseline) {
                if let topic {
                    Text(topic)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer(minLength: 8)
                Text("WHY")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.32))
                    .accessibilityHidden(true)
            }

            VStack(spacing: 10) {
                ForEach(whyRows) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(row.label)
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.55))
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Text(row.valueText)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.32))
                        }

                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.08))
                                Capsule()
                                    .fill(.white.opacity(0.40))
                                    .frame(width: geometry.size.width * min(max(row.value, 0), 1))
                            }
                        }
                        .frame(height: 4)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.label) \(row.valueText)")
                }
            }
        }
        .padding(.top, 20)
    }
}
