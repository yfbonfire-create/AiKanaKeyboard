import Foundation

@main
struct OfflineSynonymTests {
    static func main() {
        let target = AiKanaOfflineSynonyms.candidates(
            for: ["たのしい", "楽しい"],
            excluding: Set(["楽しい"]),
            limit: 100
        )
        precondition(target.count >= 5, "Not enough offline synonyms: \(target)")
        precondition(!target.contains("楽しい"), "Conversion candidate appeared as a synonym")
        precondition(Set(target).count == target.count, "Duplicate synonyms")
        let followup = AiKanaOfflineSynonyms.candidates(
            for: ["そのあと"],
            excluding: Set<String>(),
            limit: 5
        )
        precondition(followup.count == 5, "Candidate count limit is not applied")
        let missing = AiKanaOfflineSynonyms.candidates(
            for: ["にゅうりょくてすとなんちゃら"],
            excluding: Set<String>()
        )
        precondition(missing.isEmpty, "Unknown readings should have no fabricated synonyms")
        print("Offline Japanese synonym tests passed")
    }
}
