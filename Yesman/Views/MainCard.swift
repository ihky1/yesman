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
        Group {
            if isAsking || isAnswered {
                merged
            } else {
                fields
            }
        }
        .onChange(of: focus) { _, value in
            isFocused = value != nil
        }
    }

    private var merged: some View {
        HStack(alignment: .center, spacing: 12) {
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

            if isAsking {
                SubmitButton(tint: tint, isEnabled: false, isLoading: true) {}
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(.surface, radius: 28, tint: tint)
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onTapGesture { if isAnswered { onReset() } }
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

                SubmitButton(tint: tint, isEnabled: submittable, action: onSubmit)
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

/// The submit button, with a loading arc that travels around its own edge.
struct SubmitButton: View {
    var tint: OrbTint
    var isEnabled: Bool
    var isLoading: Bool = false
    var action: () -> Void

    @State private var spin: Double = 0

    var body: some View {
        ZStack {
            if isLoading {
                Circle()
                    .trim(from: 0.08, to: 0.34)
                    .stroke(tint.edge, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .frame(width: 44, height: 44)
                    .rotationEffect(.degrees(spin))
                    .onAppear {
                        spin = 0
                        withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                            spin = 360
                        }
                    }
            }

            Button(action: action) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(
                        isEnabled || isLoading ? .white.opacity(isLoading ? 0.7 : 1) : .white.opacity(0.2)
                    )
                    .frame(width: 36, height: 36)
                    .background {
                        if isEnabled || isLoading {
                            Circle()
                                .fill(.clear)
                                .background(GlassBackground(variant: .button, radius: 18, tint: tint))
                                .orbGlow(tint, radius: isLoading ? 10 : 16)
                        } else {
                            Circle().fill(.white.opacity(0.05))
                        }
                    }
            }
            .buttonStyle(PressScale())
            .disabled(!isEnabled || isLoading)
            .accessibilityLabel(isLoading ? "Asking" : "Ask")
            .animation(.easeOut(duration: 0.2), value: isEnabled)
        }
    }
}
