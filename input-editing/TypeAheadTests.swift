import Foundation

@main
struct TypeAheadTests {
    static func main() {
        let learned = ["ありがとうございます": ["ありがとうございます": 9],
                       "ありがとう": ["ありがとう": 4],
                       "よろしく": ["宜しく": 2],
                       "おはよう": ["お早う": 3]]
        let values = AiKanaTypeAhead.merge(reading: "ありが", native: ["ありが", "有難う", "ありがとう"], learned: learned)
        precondition(values.first == "ありが")
        precondition(values[1] == "有難う")
        precondition(values[3] == "ありがとうございます")
        precondition(values.contains("ありがとう"))
        precondition(!values.contains("宜しく"))
        precondition(Set(values).count == values.count)
        precondition(AiKanaTypeAhead.merge(reading: "あ", native: ["あ"], learned: learned) == ["あ"])
        precondition(AiKanaTypeAhead.merge(reading: "ありが", native: ["ありが"], learned: learned, limit: 2).count == 2)
        precondition(AiKanaTypeAhead.merge(reading: "ありが", native: [], learned: learned, limit: 0).isEmpty)
        precondition(AiKanaTypeAhead.merge(reading: "てすと", native: ["テスト", "テスト", ""], learned: learned) == ["テスト"])
        print("TYPE_AHEAD_RULES_PASS: learned prefixes, native top candidate, deduplication and limits")
    }
}

