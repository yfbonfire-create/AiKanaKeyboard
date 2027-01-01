import Foundation

/// Completes a partially typed reading from conversions the user has actually
/// selected. No network requests and no synthetic sentence generation.
enum AiKanaTypeAhead {
    static func merge(reading: String, native: [String],
                      learned: [String: [String: Int]], limit: Int = 240) -> [String] {
        guard limit > 0 else { return [] }
        var scores: [String: Int] = [:]
        if reading.count >= 2 {
            for (fullReading, words) in learned where fullReading.count > reading.count && fullReading.hasPrefix(reading) {
                for (word, score) in words where score > 0 && !word.isEmpty {
                    scores[word] = max(scores[word] ?? 0, score)
                }
            }
        }
        let personal = scores.keys.sorted {
            let left = scores[$0] ?? 0
            let right = scores[$1] ?? 0
            return left == right ? $0 < $1 : left > right
        }.prefix(12)
        // Keep an exact/native top candidate in slot zero. Completion suggestions
        // require a deliberate candidate tap, not an accidental confirm.
        var seen = Set<String>()
        var result: [String] = []
        for value in Array(native.prefix(8)) + personal + native {
            if !value.isEmpty && seen.insert(value).inserted { result.append(value) }
            if result.count >= limit { break }
        }
        return result
    }
}

