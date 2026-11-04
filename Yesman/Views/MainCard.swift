import SwiftUI

enum Field: Hashable {
    case situation, question
}

struct MainCard: View {
    @Binding var situation: String
    @Binding var question: String
    @Binding var isFocused: Bool
    @FocusState private var focus: Field?
    var isAsking: Bool
    var isAnswered: Bool
    var mode: AppMode
    var tint: OrbTint
    var onSubmit: () -> Void
    var onReset: () -> Void

    private var submittable: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isAsking
    }

    var body: some View {
        if isAsking || isAnswered {
            merged
        } else {
            fields
        }
    }

    private var merged: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !situation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(situation)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(2)
            }
            Text(question)
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.surface, radius: 28, tint: tint)
        .overlay(alignment: .bottom) {
            if isAsking { ScanLine() }
        }
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onTapGesture { if isAnswered { onReset() } }
        .onChange(of: focus) { _, value in isFocused = value != nil }
    }

    private var fields: some View {
        VStack(spacing: 12) {
            TextField(
                mode == .oracle ? "The dilemma in play..." : "What's up?",
                text: $situation,
                axis: .vertical
            )
            .lineLimit(2)
            .font(.system(size: 17))
            .foregroundStyle(.white.opacity(0.92))
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(height: 92, alignment: .topLeading)
            .glass(fieldVariant(for: .situation), radius: 28, tint: tint)
            .focused($focus, equals: .situation)

            HStack(spacing: 8) {
                TextField("Ask me", text: $question)
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.92))
                    .focused($focus, equals: .question)
                    .submitLabel(.go)
                    .onSubmit { if submittable { onSubmit() } }

                Button(action: onSubmit) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(submittable ? .white : .white.opacity(0.2))
                        .frame(width: 36, height: 36)
                        .background {
                            if submittable {
                                Circle()
                                    .fill(.clear)
                                    .background(GlassBackground(variant: .button, radius: 18, tint: tint))
                                    .orbGlow(tint, radius: 16)
                            } else {
                                Circle().fill(.white.opacity(0.05))
                            }
                        }
                }
                .buttonStyle(PressScale())
                .disabled(!submittable)
                .animation(.easeOut(duration: 0.2), value: submittable)
            }
            .padding(.leading, 24)
            .padding(.trailing, 12)
            .frame(height: 60)
            .glass(fieldVariant(for: .question), radius: 28, tint: tint)
        }
    }

    private func fieldVariant(for field: Field) -> GlassVariant {
        if focus == field { return .focused }
        if focus != nil { return .quiet }
        return .surface
    }
}

/// A 2px white line travelling across the card while the model works.
struct ScanLine: View {
    @State private var progress: CGFloat = -1

    var body: some View {
        GeometryReader { geometry in
            Rectangle()
                .fill(.white)
                .frame(width: geometry.size.width / 3)
                .offset(x: progress * geometry.size.width)
                .onAppear {
                    withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                        progress = 1
                    }
                }
        }
        .frame(height: 2)
        .background(.white.opacity(0.1))
        .clipShape(Capsule())
        .padding(.horizontal, 0)
    }
}
