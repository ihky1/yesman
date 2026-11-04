import SwiftUI

enum OraclePhrases {
    static let fallback = [
        "don't hedge",
        "the cost is sunk",
        "wait 48 hours",
        "unlikely to repeat",
        "assume good faith",
        "act on sight",
        "write it down first",
        "the friction is real",
        "take the spread",
        "do not engage",
        "measure twice",
        "walk away now",
        "preserve optionality",
        "the variance is high",
    ]

    private static let key = "yesman.phrases.v1"

    static func load() -> [String] {
        guard let stored = UserDefaults.standard.stringArray(forKey: key), !stored.isEmpty else {
            return fallback
        }
        return stored
    }

    static func save(_ phrases: [String]) {
        UserDefaults.standard.set(phrases, forKey: key)
    }
}

struct RootView: View {
    @State private var mode: AppMode = .ask
    @State private var situation = ""
    @State private var question = ""
    @State private var isFieldFocused = false
    @State private var isAsking = false
    @State private var active: Session?
    @State private var sessions: [Session] = SessionStore.load()
    @State private var phrases: [String] = OraclePhrases.load()
    @State private var menuOpen = false
    @State private var screen: MenuScreen?
    @State private var customOpen = false
    @State private var errorText: String?

    private let client = SystemOneClient()

    private var tint: OrbTint {
        if isAsking { return .asking }
        if let active {
            if active.oraclePhrase != nil { return .oracle }
            switch active.word {
            case "yes": return .yes
            case "no": return .no
            default: return .maybe
            }
        }
        if mode != .ask { return .oracle }
        return .idle
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VerdictCore(tint: tint, isAsking: isAsking, isRevealed: active != nil && !isAsking)
                .frame(width: 400, height: 400)
                .opacity(orbOpacity)
                .blur(radius: orbBlur)
                .scaleEffect(orbScale)
                .offset(y: active != nil ? -80 : (isFieldFocused ? -24 : 0))
                .animation(.easeInOut(duration: 0.7), value: tint)
                .animation(.easeInOut(duration: 0.4), value: active?.id)

            RadialGradient(
                colors: [.clear, .black.opacity(0.45)],
                center: .center,
                startRadius: 200,
                endRadius: 560
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            content
        }
        .overlay {
            if menuOpen {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { menuOpen = false } }
            }
        }
        .overlay(alignment: .topLeading) {
            if menuOpen {
                MenuPopover(
                    tint: tint,
                    onSelect: { screen = $0 },
                    onClose: { withAnimation(.easeOut(duration: 0.2)) { menuOpen = false } }
                )
                .padding(.leading, 24)
                .padding(.top, 68)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-demo") {
                situation = "I'm 29, rent 18,000, income 95,000, savings 60,000. My winter coat is torn and I can't get to work in -15 without one."
                question = "should I buy a 4000 jacket"
                await submit()
            } else if arguments.contains("-maybe") {
                situation = "Should I move to Berlin? My girlfriend doesn't want to go."
                question = "should I take the job"
                await submit()
            } else if arguments.contains("-oracle") {
                mode = .oracle
                situation = "Two offers on the table, both fine."
                question = "which one"
                await submit()
            } else if arguments.contains("-asking") {
                situation = "Two offers on the table, both fine."
                question = "which one"
                isAsking = true
            } else if arguments.contains("-menu") {
                menuOpen = true
            } else if arguments.contains("-history") {
                screen = .history
            } else if arguments.contains("-store") {
                screen = .store
            }
            #endif
        }
    }

    private var orbOpacity: Double {
        if screen != nil || customOpen { return 0.05 }
        if active != nil { return 0.95 }
        if isFieldFocused { return 0.7 }
        return 1
    }

    private var orbBlur: CGFloat {
        if screen != nil || customOpen { return 20 }
        if active != nil { return 0 }
        return 0
    }

    private var orbScale: CGFloat {
        if screen != nil || customOpen { return 0.9 }
        if active != nil { return 0.75 }
        if isFieldFocused { return 0.9 }
        return 1
    }

    @ViewBuilder private var content: some View {
        VStack(spacing: 0) {
            if let screen {
                screenView(screen)
            } else if customOpen {
                CustomScreen(
                    phrases: phrases,
                    onSave: { phrases = $0; OraclePhrases.save($0) },
                    onDone: { customOpen = false }
                )
            } else {
                main
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var main: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack {
                    MenuButton(tint: tint, isOpen: menuOpen) {
                        withAnimation(.easeOut(duration: 0.2)) { menuOpen.toggle() }
                    }
                    Spacer()
                }
                ModePill(mode: $mode, isFieldFocused: isFieldFocused, tint: tint)
            }
            .frame(height: 48)
            .padding(.bottom, 8)

            if mode == .custom && active == nil {
                Button("Edit custom phrase set") { customOpen = true }
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .buttonStyle(.plain)
                    .padding(.bottom, 8)
            }

            Spacer(minLength: 120)

            if let active, !isAsking {
                AnswerView(
                    session: active,
                    onAddContext: { self.active = nil },
                    onAskAnother: resetToEmpty
                )
            }

            Spacer(minLength: 0)

            if let errorText {
                Text(errorText)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
            }

            MainCard(
                situation: $situation,
                question: $question,
                isFocused: $isFieldFocused,
                isAsking: isAsking,
                isAnswered: active != nil,
                mode: mode,
                tint: tint,
                onSubmit: { Task { await submit() } },
                onReset: resetToEmpty
            )
            .padding(.top, 8)
        }
        .onChange(of: mode) { _, _ in
            if active != nil { resetToEmpty() }
        }
    }

    @ViewBuilder private func screenView(_ screen: MenuScreen) -> some View {
        switch screen {
        case .history:
            HistoryScreen(
                sessions: sessions,
                onSelect: { open($0) },
                onClear: { sessions = []; SessionStore.save([]) },
                onDone: { self.screen = nil }
            )
        case .store:
            StoreScreen(unlocked: Quota.left >= Quota.paid, onDone: { self.screen = nil })
        case .settings:
            SettingsScreen(onDone: { self.screen = nil })
        case .about:
            AboutScreen(onDone: { self.screen = nil })
        }
    }

    private func open(_ session: Session) {
        situation = session.situation
        question = session.question
        active = session
        screen = nil
    }

    private func resetToEmpty() {
        situation = ""
        question = ""
        active = nil
        errorText = nil
    }

    private func submit() async {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isAsking else { return }
        guard Quota.left > 0 else {
            errorText = "No questions left. Unlock 10,000 in the Store."
            screen = .store
            return
        }

        Haptics.tap(.light)
        isAsking = true
        errorText = nil
        defer { isAsking = false }

        do {
            if mode == .ask {
                let result = try await client.ask(situation: situation, question: trimmed)
                guard result.fits >= 0.4 else {
                    errorText = "This doesn't look like a decision I can weigh. Try a choice you could actually act on."
                    return
                }
                Quota.left -= 1
                let session = Session(
                    situation: situation,
                    question: trimmed,
                    word: result.band.rawValue,
                    probability: result.verdict,
                    bars: result.bars.map(\.value),
                    oraclePhrase: nil,
                    mode: mode.rawValue,
                    kind: result.kind,
                    kindSource: "auto"
                )
                Haptics.tap(.medium)
                withAnimation(.easeOut(duration: 0.3)) { active = session }
                if session.word != "maybe" { remember(session) }
            } else {
                let set = mode == .oracle ? OraclePhrases.fallback : phrases
                let result = try await client.oracle(
                    situation: situation,
                    question: trimmed,
                    phrases: set
                )
                Quota.left -= 1
                let session = Session(
                    situation: situation,
                    question: trimmed,
                    word: result.probability >= 0.5 ? "yes" : "no",
                    probability: result.probability,
                    bars: [0, 0, 0],
                    oraclePhrase: result.phrase,
                    mode: mode.rawValue,
                    kind: nil,
                    kindSource: "auto"
                )
                Haptics.tap(.medium)
                withAnimation(.easeOut(duration: 0.3)) { active = session }
                remember(session)
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func remember(_ session: Session) {
        sessions.insert(session, at: 0)
        SessionStore.save(sessions)
    }
}
