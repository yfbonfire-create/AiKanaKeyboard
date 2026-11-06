import Foundation

/// Offline multi-word composition over Mozc OSS dictionary entries.
/// This is a lightweight segmenter, NOT the upstream Mozc C++ converter.
/// It helps with phrases while native Mozc engine integration is investigated.
enum MozcDictionarySegmenter {
    private struct Path {
        let text: String
        let score: Int
        let dictionaryParts: Int
    }

    static func convert(
        _ reading: String,
        dictionary: [String: [String]],
        fallback: [String: [String]]
    ) -> [String] {
        let chars = Array(reading)
        let length = chars.count
        guard (3...40).contains(length),
              chars.allSatisfy({
                  $0.unicodeScalars.allSatisfy { (0x3040...0x309F).contains($0.value) }
              }) else { return [] }

        var best = Array(repeating: [Path](), count: length + 1)
        best[length] = [Path(text: "", score: 0, dictionaryParts: 0)]
        for i in stride(from: length - 1, through: 0, by: -1) {
            var choices: [Path] = []
            let limit = min(14, length - i)
            for count in 1...limit {
                let key = String(chars[i..<(i + count)])
                let candidates = (dictionary[key] ?? fallback[key] ?? [])
                for (rank, word) in candidates.prefix(4).enumerated() {
                    for suffix in best[i + count] {
                        choices.append(Path(
                            text: word + suffix.text,
                            score: suffix.score + count * count * 6 - 18 - rank * 6,
                            dictionaryParts: suffix.dictionaryParts + 1
                        ))
                    }
                }
            }
            // Preserve unknown particles, conjugations and kana segments.
            for suffix in best[i + 1] {
                choices.append(Path(
                    text: String(chars[i]) + suffix.text,
                    score: suffix.score - 30,
                    dictionaryParts: suffix.dictionaryParts
                ))
            }
            var seen = Set<String>()
            best[i] = choices.sorted { $0.score > $1.score }.filter {
                seen.insert($0.text).inserted
            }.prefix(12).map { $0 }
        }
        let results = best[0].filter { $0.dictionaryParts >= 2 && $0.text != reading }
        return Array(results.prefix(10).map(\.text))
    }
}
