import Foundation

enum AiKanaCandidateRanking {
    static func rank(reading: String, candidates: [String], learned: [String: [String: Int]],
                     preserveLiteral: Bool = false) -> [String] {
        let scores = learned[reading] ?? [:]
        let personal = scores.keys.filter { (scores[$0] ?? 0) > 0 && !$0.isEmpty }
            .sorted { a, b in
                let left = scores[a] ?? 0, right = scores[b] ?? 0
                return left == right ? a < b : left > right
            }
        var seen = Set<String>()
        let values = (personal + candidates).filter { !$0.isEmpty && seen.insert($0).inserted }
        let positions = Dictionary(uniqueKeysWithValues: values.enumerated().map { ($0.element, $0.offset) })
        return values.sorted { a, b in
            if preserveLiteral {
                if a == reading { return b != reading }
                if b == reading { return false }
            }
            let left = scores[a] ?? 0, right = scores[b] ?? 0
            if left != right { return left > right }
            return (positions[a] ?? 0) < (positions[b] ?? 0)
        }
    }
}
