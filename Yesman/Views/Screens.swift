import SwiftUI

struct ScreenHeader: View {
    let title: String
    var trailing: String = "Done"
    var trailingAction: (() -> Void)? = nil
    var leading: (title: String, action: () -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 28))
                .tracking(-0.5)
                .foregroundStyle(.white.opacity(0.92))
            Spacer()
            if let leading {
                Button(leading.title, action: leading.action)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.32))
                    .buttonStyle(.plain)
            }
            if let trailingAction {
                Button(trailing, action: trailingAction)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 24)
    }
}

struct HistoryScreen: View {
    let sessions: [Session]
    var onSelect: (Session) -> Void
    var onClear: () -> Void
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                title: "History",
                trailingAction: onDone,
                leading: sessions.isEmpty ? nil : ("Clear", onClear)
            )

            if sessions.isEmpty {
                Spacer()
                Text("Nothing yet. Ask something.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.32))
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(sessions) { session in
                            Button {
                                onSelect(session)
                            } label: {
                                HStack(spacing: 16) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(session.question)
                                            .font(.system(size: 15))
                                            .foregroundStyle(.white.opacity(0.92))
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        Text(RelativeTime.format(session.createdAt))
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(.white.opacity(0.32))
                                    }
                                    Spacer(minLength: 0)
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(session.oraclePhrase == nil ? session.word : "oracle")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(session.oraclePhrase == nil
                                                             ? Palette.band(session.band)
                                                             : .white.opacity(0.6))
                                        Text(String(format: "%.2f", session.probability))
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(.white.opacity(0.32))
                                    }
                                }
                                .padding(.horizontal, 20)
                                .frame(height: 72)
                                .frame(maxWidth: .infinity)
                                .glass(.surface, radius: 20, tint: .neutral)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
    }
}

struct StoreScreen: View {
    @State private var unlocked: Bool
    @State private var status: String?
    var onDone: () -> Void

    init(unlocked: Bool, onDone: @escaping () -> Void) {
        _unlocked = State(initialValue: unlocked)
        self.onDone = onDone
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Store", trailingAction: onDone)

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "bag")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(width: 18)
                    Text("10,000 questions")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.92))
                    Spacer()
                    Text("€4.99")
                        .font(.system(size: 15, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 20)
                .frame(height: 56)
                .glass(.surface, radius: 20, tint: .neutral)

                Button {
                    Quota.unlock()
                    unlocked = true
                    status = "Unlocked"
                } label: {
                    Text(status ?? (unlocked ? "Purchased" : "Purchase"))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .glass(.button, radius: 24, tint: .neutral)
                        .orbGlow(.neutral, radius: 18)
                }
                .buttonStyle(PressScale())
                .disabled(unlocked)

                Button {
                    Quota.unlock()
                    unlocked = true
                    status = "Restored"
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Restore purchase")
                    }
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .glass(.button, radius: 20, tint: .neutral)
                }
                .buttonStyle(PressScale())
            }

            Text("Single unlock. No subscription, no advertising, no analytics.")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.32))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 32)
                .padding(.horizontal, 4)

            Spacer()
        }
    }
}

struct SettingsScreen: View {
    @AppStorage("yesman.haptics") private var haptics = true
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Settings", trailingAction: onDone)

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "hand.tap")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(width: 18)
                    Text("Haptics")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.92))
                    Spacer()
                    Toggle("", isOn: $haptics)
                        .labelsHidden()
                        .tint(.white.opacity(0.25))
                }
                .padding(.horizontal, 20)
                .frame(height: 56)
                .glass(.surface, radius: 20, tint: .neutral)

                HStack(spacing: 12) {
                    Image(systemName: "number.circle")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(width: 18)
                    Text("Questions left")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.92))
                    Spacer()
                    Text("\(Quota.left)")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.32))
                }
                .padding(.horizontal, 20)
                .frame(height: 56)
                .glass(.surface, radius: 20, tint: .neutral)
            }

            Spacer()
        }
    }
}

struct AboutScreen: View {
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "About", trailingAction: onDone)

            Text("""
            yesman answers a personal decision with one number and three checks. It is not an assistant, not a chat, not a friend. It never writes advice, never explains itself in sentences, and never asks a follow-up question. Its whole output is a number you can argue with.
            """)
            .font(.system(size: 13))
            .foregroundStyle(.white.opacity(0.55))
            .lineSpacing(4)
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("version 1.0 · liquid glass")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.white.opacity(0.32))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)

            Spacer()
        }
        .padding(.horizontal, 4)
    }
}

struct CustomScreen: View {
    @State private var text: String
    var onSave: ([String]) -> Void
    var onDone: () -> Void

    init(phrases: [String], onSave: @escaping ([String]) -> Void, onDone: @escaping () -> Void) {
        _text = State(initialValue: phrases.joined(separator: "\n"))
        self.onSave = onSave
        self.onDone = onDone
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Custom Phrases", trailing: "Save") {
                let list = text
                    .split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if !list.isEmpty { onSave(list) }
                onDone()
            }

            Text("One oracle phrase per line (rendered lowercase at 46pt):")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 16)

            TextEditor(text: $text)
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.92))
                .scrollContentBackground(.hidden)
                .padding(12)
                .glass(.surface, radius: 24, tint: .neutral)

            Spacer(minLength: 0)
        }
    }
}
