import Foundation

struct AskResult {
    let kind: String
    let verdict: Double
    let fits: Double
    let bars: [BarDisplay]
    var band: Band { Band(verdict: verdict) }
}

struct OracleResult {
    let phrase: String
    let probability: Double
}

private struct SystemOneRequest: Encodable {
    let model: String
    let state: [String: String]
    let questions: [String: Question]
}

private struct Question: Encodable {
    let type: String
    let instructions: String
    var criteria: [String: String]?
}

private struct SystemOneResponse: Decodable {
    let model: String
    let answers: [String: Answer]
}

private struct Answer: Decodable {
    let type: String
    let noul: Double?
    let choice: String?
    let probabilities: [String: Double]?
}

enum SystemOneError: LocalizedError {
    case missingKey
    case http(Int, String)
    case malformed(String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "No API key. Add JEV_API_KEY to Config/Secrets.xcconfig"
        case let .http(code, body):
            return "HTTP \(code): \(body.prefix(200))"
        case let .malformed(what):
            return "Malformed response: \(what)"
        }
    }
}

/// One request carries the topic, the fit check, the verdict and three checks
/// for every topic (speculative fan-out). The UI reads one triple.
struct SystemOneClient {
    /// In production this stays nil and `baseURL` points at the proxy.
    var apiKey: String? = Bundle.main.object(forInfoDictionaryKey: "JEVAPIKey") as? String
    var baseURL = URL(string: "https://api.typesafe.ai/v1/systemone")!

    func ask(situation: String, question: String) async throws -> AskResult {
        var questions: [String: Question] = [
            "kind": Question(
                type: "choice",
                instructions: "What kind of decision is `question`? Judge by what the user is weighing, not by where it happens.",
                criteria: Taxonomy.kinds
            ),
            "verdict": Question(
                type: "noul",
                instructions: "Should the user do it, based on `question`?"
            ),
            "fits": Question(
                type: "noul",
                instructions: "Does `question` describe a real decision the user could act on?",
                criteria: Taxonomy.fitsCriteria
            ),
        ]
        for (kind, bars) in Taxonomy.bars {
            for bar in bars {
                questions["\(kind)_\(bar.name)"] = Question(type: "noul", instructions: bar.instructions)
            }
        }

        let decoded = try await post(
            state: ["situation": situation, "question": question],
            questions: questions
        )
        guard let kind = decoded.answers["kind"]?.choice else {
            throw SystemOneError.malformed("no kind")
        }
        guard let verdict = decoded.answers["verdict"]?.noul else {
            throw SystemOneError.malformed("no verdict")
        }
        let bars = (Taxonomy.bars[kind] ?? []).map { bar in
            BarDisplay(
                name: bar.name,
                label: bar.label,
                value: decoded.answers["\(kind)_\(bar.name)"]?.noul ?? 0
            )
        }
        return AskResult(
            kind: kind,
            verdict: verdict,
            fits: decoded.answers["fits"]?.noul ?? 1,
            bars: bars
        )
    }

    func oracle(situation: String, question: String, phrases: [String]) async throws -> OracleResult {
        var seen = Set<String>()
        let unique = phrases
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
        guard !unique.isEmpty else {
            throw SystemOneError.malformed("empty phrase set")
        }
        let questions = [
            "phrase": Question(
                type: "choice",
                instructions: "Which phrase answers the user's question about `situation`?",
                criteria: Dictionary(uniqueKeysWithValues: unique.map { ($0, $0) })
            ),
        ]
        let decoded = try await post(
            state: ["situation": situation, "question": question],
            questions: questions
        )
        guard let phrase = decoded.answers["phrase"]?.choice else {
            throw SystemOneError.malformed("no phrase")
        }
        let probability = decoded.answers["phrase"]?.probabilities?[phrase] ?? 0
        return OracleResult(phrase: phrase, probability: probability)
    }

    private func post(state: [String: String], questions: [String: Question]) async throws -> SystemOneResponse {
        var request = URLRequest(url: baseURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        if let apiKey, !apiKey.isEmpty {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(
            SystemOneRequest(model: "jev-1.14.0", state: state, questions: questions)
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            throw SystemOneError.http(status, String(decoding: data, as: UTF8.self))
        }
        return try JSONDecoder().decode(SystemOneResponse.self, from: data)
    }
}
