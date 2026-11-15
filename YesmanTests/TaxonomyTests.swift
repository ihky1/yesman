import XCTest
@testable import Yesman

final class TaxonomyTests: XCTestCase {
    func testEveryKindHasThreeLabeledChecks() {
        XCTAssertEqual(Taxonomy.kinds.count, 10)

        for kind in Taxonomy.kinds.keys {
            let bars = Taxonomy.bars[kind]
            XCTAssertEqual(bars?.count, 3, "kind \(kind)")
            XCTAssertNotNil(Taxonomy.kindLabels[kind], "kind label \(kind)")

            for bar in bars ?? [] {
                XCTAssertFalse(bar.name.isEmpty)
                XCTAssertFalse(bar.label.isEmpty)
                XCTAssertFalse(bar.instructions.isEmpty)
                XCTAssertFalse(bar.label.contains("_"), "internal key in label \(bar.label)")
            }
        }
    }

    func testBarNamesMapToCurrentLabelsInStoredOrder() {
        let rows = Taxonomy.displayBars(
            kind: "purchase",
            names: ["impulse", "control", "will_use"],
            values: [0.2, 0.8, 0.6]
        )

        XCTAssertEqual(rows.map(\.label), [
            "Is this impulse or need?",
            "Is it under your control?",
            "Will you still use it in a month?",
        ])
        XCTAssertEqual(rows.map(\.value), [0.2, 0.8, 0.6])
    }

    func testOldBarsFallBackToTaxonomyOrder() {
        let rows = Taxonomy.displayBars(kind: "purchase", names: nil, values: [0.2, 0.8, 0.6])

        XCTAssertEqual(rows.map(\.name), ["control", "will_use", "impulse"])
        XCTAssertEqual(rows.map(\.label), [
            "Is it under your control?",
            "Will you still use it in a month?",
            "Is this impulse or need?",
        ])
    }

    func testValueFormattingUsesTwoDecimals() {
        XCTAssertEqual(BarDisplay(name: "a", label: "A", value: 0.8).valueText, "0.80")
        XCTAssertEqual(BarDisplay(name: "a", label: "A", value: 0.826).valueText, "0.83")
        XCTAssertEqual(BarDisplay(name: "a", label: "A", value: 1).valueText, "1.00")
    }
}

final class SessionMigrationTests: XCTestCase {
    func testOldSessionJSONDecodesWithoutBarNames() throws {
        let json = """
        [{"id":"00000000-0000-0000-0000-000000000000","createdAt":0,"situation":"s","question":"q","word":"yes","probability":0.7,"bars":[0.1,0.2,0.3],"mode":"Ask","kind":"purchase","kindSource":"auto"}]
        """.data(using: .utf8)!

        let sessions = try JSONDecoder().decode([Session].self, from: json)

        XCTAssertEqual(sessions.count, 1)
        XCTAssertNil(sessions[0].barNames)
        XCTAssertEqual(sessions[0].bars, [0.1, 0.2, 0.3])
    }

    func testSessionRoundTripsWithBarNames() throws {
        let session = Session(
            situation: "s",
            question: "q",
            word: "no",
            probability: 0.2,
            bars: [0.1, 0.2, 0.3],
            barNames: ["control", "will_use", "impulse"],
            oraclePhrase: nil,
            mode: "Ask",
            kind: "purchase",
            kindSource: "auto"
        )

        let decoded = try JSONDecoder()
            .decode(Session.self, from: JSONEncoder().encode(session))

        XCTAssertEqual(decoded.barNames, ["control", "will_use", "impulse"])
    }
}
