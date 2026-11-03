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

    static let bars: [String: [(name: String, instructions: String)]] = [
        "purchase": [
            ("control", "Is the outcome under the user's control?"),
            ("will_use", "Will the user still use this in a month?"),
            ("impulse", "Is this driven by impulse rather than need?"),
        ],
        "money": [
            ("reversible", "Can the user undo this if it goes wrong?"),
            ("afford_loss", "Could the user absorb the worst case?"),
            ("others_money", "Is someone else's money or livelihood involved?"),
        ],
        "work": [
            ("control", "Is the outcome under the user's control?"),
            ("fear", "Is this driven by fear rather than fact?"),
            ("decided", "Has the user already made the decision?"),
        ],
        "study": [
            ("toward_goal", "Does this move the user toward the work they want?"),
            ("affordable", "Can the user afford the transition?"),
            ("smaller_test", "Is there a smaller way to test this first?"),
        ],
        "relationship": [
            ("control", "Is the outcome under the user's control?"),
            ("hot", "Is this driven by a temporary emotion?"),
            ("matters", "Will this still matter in a month?"),
        ],
        "confront": [
            ("my_business", "Is this the user's business to act on?"),
            ("could_harm", "Could this harm someone involved?"),
            ("right_moment", "Is now the right moment?"),
        ],
        "time": [
            ("urgent", "Is this actually urgent?"),
            ("postponable", "Can this be postponed without harm?"),
            ("others_affected", "Does this affect other people?"),
        ],
        "risk": [
            ("catastrophic", "Could the worst outcome be catastrophic?"),
            ("reversible", "Is the outcome reversible?"),
            ("smaller_test", "Is there a smaller way to test this first?"),
        ],
        "habit": [
            ("toward_goal", "Does this move the user toward their goal?"),
            ("will_stick", "Will the user keep this up in a month?"),
            ("right_moment", "Is now the right moment to start?"),
        ],
        "move": [
            ("reversible", "Can the user move back easily?"),
            ("ties", "Would this break ties the user values?"),
            ("tested", "Has the user tried living there before?"),
        ],
    ]
}
