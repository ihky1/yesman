import Foundation

/// The verdict band. A raw probability is not an answer: 0.51 is not "yes".
enum Band: String {
    case yes, no, maybe

    init(verdict: Double) {
        if verdict > 0.6 {
            self = .yes
        } else if verdict < 0.4 {
            self = .no
        } else {
            self = .maybe
        }
    }

    var label: String {
        switch self {
        case .yes: return "YES"
        case .no: return "NO"
        case .maybe: return "MAYBE"
        }
    }
}

/// What kind of decision this is, and the three checks shown under the number.
/// Keep this file the single source of truth for thresholds and wording.
enum Taxonomy {
    static let kinds: [String: String] = [
        "purchase": "Buying or paying for a thing or a service for the user themselves.",
        "money": "Money as an asset: lending, borrowing, investing, selling, a loan. Not a purchase.",
        "work": "The job itself: employer, team, task, workload, salary, staying or leaving.",
        "study": "Learning or retraining: a course, school, a new profession.",
        "relationship": "Personal ties: partner, family, friend. Closeness, feelings, contact, apologizing.",
        "confront": "Telling someone what they may not want to hear, or asking them to change.",
        "time": "When to do something the user has already decided to do. Not whether to do it.",
        "risk": "Trying something that could go wrong, where the danger is the question.",
        "habit": "A routine or a personal goal: starting, quitting, keeping something up.",
        "move": "Changing where the user lives: another city or country, relocation.",
    ]

    /// "Nothing fits" is a question, not an option in `kinds`.
    static let fitsCriteria: [String: String] = [
        "true": "A concrete choice about the user's own life that they could act on now.",
        "false": "Nonsense, a hypothetical with nothing to act on, or a question about facts the user cannot change.",
    ]

    static let kindLabels: [String: String] = [
        "purchase": "Buying something",
        "money": "Money and lending",
        "work": "Work and career",
        "study": "Studying",
        "relationship": "Family and friends",
        "confront": "Telling someone something",
        "time": "Timing",
        "risk": "Risk",
        "habit": "Habits",
        "move": "Moving",
    ]

    static let bars: [String: [(name: String, label: String, instructions: String)]] = [
        "purchase": [
            ("control", "Is it under your control?", "Is the outcome under the user's control?"),
            ("will_use", "Will you still use it in a month?", "Will the user still use this in a month?"),
            ("impulse", "Is this impulse or need?", "Is this driven by impulse rather than need?"),
        ],
        "money": [
            ("reversible", "Can you undo it?", "Can the user undo this if it goes wrong?"),
            ("afford_loss", "Can you absorb the worst case?", "Could the user absorb the worst case?"),
            ("others_money", "Is someone else's money involved?", "Is someone else's money or livelihood involved?"),
        ],
        "work": [
            ("control", "Is it under your control?", "Is the outcome under the user's control?"),
            ("fear", "Is this fear or fact?", "Is this driven by fear rather than fact?"),
            ("decided", "Have you already decided?", "Has the user already made the decision?"),
        ],
        "study": [
            ("toward_goal", "Does it move you toward the work you want?", "Does this move the user toward the work they want?"),
            ("affordable", "Can you afford the transition?", "Can the user afford the transition?"),
            ("smaller_test", "Is there a smaller test?", "Is there a smaller way to test this first?"),
        ],
        "relationship": [
            ("control", "Is it under your control?", "Is the outcome under the user's control?"),
            ("hot", "Is this a temporary emotion?", "Is this driven by a temporary emotion?"),
            ("matters", "Will it still matter in a month?", "Will this still matter in a month?"),
        ],
        "confront": [
            ("my_business", "Is this your business to act on?", "Is this the user's business to act on?"),
            ("could_harm", "Could it harm someone?", "Could this harm someone involved?"),
            ("right_moment", "Is now the right moment?", "Is now the right moment?"),
        ],
        "time": [
            ("urgent", "Is it actually urgent?", "Is this actually urgent?"),
            ("postponable", "Can it wait without harm?", "Can this be postponed without harm?"),
            ("others_affected", "Does it affect other people?", "Does this affect other people?"),
        ],
        "risk": [
            ("catastrophic", "Could the worst case be catastrophic?", "Could the worst outcome be catastrophic?"),
            ("reversible", "Can you undo it?", "Is the outcome reversible?"),
            ("smaller_test", "Is there a smaller test?", "Is there a smaller way to test this first?"),
        ],
        "habit": [
            ("toward_goal", "Does it move you toward your goal?", "Does this move the user toward their goal?"),
            ("will_stick", "Will you keep it up in a month?", "Will the user keep this up in a month?"),
            ("right_moment", "Is now the right moment?", "Is now the right moment to start?"),
        ],
        "move": [
            ("reversible", "Can you move back easily?", "Can the user move back easily?"),
            ("ties", "Would it break ties you value?", "Would this break ties the user values?"),
            ("tested", "Have you tried living there?", "Has the user tried living there before?"),
        ],
    ]

    /// Resolves stored bar names to current labels; old sessions fall back to taxonomy order.
    static func displayBars(kind: String?, names: [String]?, values: [Double]) -> [BarDisplay] {
        guard let kind, let kindBars = bars[kind] else { return [] }
        let labels = Dictionary(uniqueKeysWithValues: kindBars.map { ($0.name, $0.label) })

        return values.enumerated().compactMap { index, value in
            var name: String?
            var label: String?

            if let names, index < names.count {
                name = names[index]
                label = labels[names[index]]
            }
            if label == nil, index < kindBars.count {
                name = kindBars[index].name
                label = kindBars[index].label
            }
            guard let name, let label else { return nil }
            return BarDisplay(name: name, label: label, value: value)
        }
    }
}

/// One labeled check in the answer's WHY block.
struct BarDisplay: Identifiable, Equatable {
    let name: String
    let label: String
    let value: Double

    var id: String { name }

    var valueText: String { String(format: "%.2f", value) }
}
