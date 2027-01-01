import Foundation

enum AiKanaCandidateRanking {
    /// Keep exact/native conversions ahead of broad dictionary completions.
    /// Full-name matches stay visible without promoting short ambiguous names.
    static func combine(reading: String, native: [String], exact: [String],
                        names: [String], predictions: [String]) -> [String] {
        let front = reading.count >= 5
            ? Array(native.prefix(1)) + Array(names.prefix(8)) + Array(native.dropFirst().prefix(7))
            : Array(native.prefix(8))
        var seen = Set<String>()
        let groups = [front, Array(exact.prefix(8)), Array(names.prefix(12)),
            Array(predictions.prefix(8)), native, exact, names, predictions]
        var result: [String] = []
        for group in groups {
            for word in group where !word.isEmpty && seen.insert(word).inserted { result.append(word) }
        }
        return result
    }

    /// Model likelihood alone is not a calibrated replacement for the native
    /// top choice. Keep slot zero and constrain changes to its nearby choices.
    static func contextual(base: [String], ranked: [String]) -> [String] {
        guard let first = base.first else { return [] }
        let allowed = Set(base.prefix(8))
        var seen = Set<String>()
        return ([first] + ranked.filter { allowed.contains($0) } + base)
            .filter { seen.insert($0).inserted }
    }
    static func rank(reading: String, candidates: [String], learned: [String: [String: Int]],
                     preserveLiteral: Bool = false, recent: [String: String]? = nil) -> [String] {
        let scores = learned[reading] ?? [:]
        let lastExplicit = recent.flatMap { $0[reading] }
        let preferred = lastExplicit.flatMap { (scores[$0] ?? 0) > 0 ? $0 : nil }
        // Old versions also counted automatic confirmations. Retain those words
        // without promoting them until the user makes an explicit selection.
        let trustHistory = recent == nil || preferred != nil
        let personal = scores.keys.filter { (scores[$0] ?? 0) > 0 && !$0.isEmpty }
            .sorted { a, b in
                let left = scores[a] ?? 0, right = scores[b] ?? 0
                return left == right ? a < b : left > right
            }
        var seen = Set<String>()
        let combined = trustHistory ? personal + candidates : candidates + personal
        let values = combined.filter { !$0.isEmpty && seen.insert($0).inserted }
        let positions = Dictionary(uniqueKeysWithValues: values.enumerated().map { ($0.element, $0.offset) })
        return values.sorted { a, b in
            if preserveLiteral {
                if a == reading { return b != reading }
                if b == reading { return false }
            }
            if let preferred {
                if a == preferred { return b != preferred }
                if b == preferred { return false }
            }
            let left = trustHistory ? (scores[a] ?? 0) : 0
            let right = trustHistory ? (scores[b] ?? 0) : 0
            if left != right { return left > right }
            return (positions[a] ?? 0) < (positions[b] ?? 0)
        }
    }
}

