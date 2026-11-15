import Foundation

struct Session: Identifiable, Codable, Equatable {
    var id = UUID()
    var createdAt = Date()
    var situation: String
    var question: String
    var word: String            // yes | no | maybe
    var probability: Double
    var bars: [Double]          // 0...1, three values
    var barNames: [String]?     // stable keys for labels; nil on old sessions
    var oraclePhrase: String?
    var mode: String            // Ask | Oracle
    var kind: String?
    var kindSource: String      // auto | user

    var band: Band { Band(verdict: probability) }
}

enum SessionStore {
    private static let key = "yesman.sessions.v1"

    static func load() -> [Session] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let sessions = try? JSONDecoder().decode([Session].self, from: data)
        else { return [] }
        return sessions
    }

    static func save(_ sessions: [Session]) {
        guard let data = try? JSONEncoder().encode(sessions) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

/// The proxy will own this once it exists; until then the count is local.
enum Quota {
    static let free = 25
    static let paid = 10_000
    private static let key = "yesman.questionsLeft.v1"

    static var left: Int {
        get {
            let stored = UserDefaults.standard.object(forKey: key) as? Int
            return stored ?? free
        }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func unlock() { left = paid }
}

enum RelativeTime {
    static func format(_ date: Date) -> String {
        let seconds = Int(Date().timeIntervalSince(date))
        if seconds < 45 { return "just now" }
        let minutes = seconds / 60
        if minutes < 1 { return "just now" }
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h ago" }
        let days = hours / 24
        if days == 1 { return "yesterday" }
        if days < 7 { return "\(days)d ago" }
        return "\(days / 7)w ago"
    }
}
