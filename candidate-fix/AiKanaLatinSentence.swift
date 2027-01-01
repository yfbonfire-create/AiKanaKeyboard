import Foundation

/// Whole-sentence spelling alternatives. Unmatched text is converted exactly
/// once and retained; this does not translate or freely generate sentences.
enum AiKanaLatinSentence {
    struct Piece {
        let reading: String
        let spellings: [String]
    }
    private struct Term {
        let letters: [Character]
        let spellings: [String]
        let strict: Bool
    }
    static func normalized(_ value: String) -> String {
        let wide = value.precomposedStringWithCompatibilityMapping
        return String(String.UnicodeScalarView(wide.unicodeScalars.map {
            (0x30A1...0x30F6).contains($0.value) ? UnicodeScalar($0.value - 0x60)! : $0
        }))
    }
    private static func parse(_ data: String) -> [String: [String]] {
        var out: [String: [String]] = [:]
        for row in data.split(separator: "\n") {
            let fields = row.split(separator: "\t")
            if fields.count >= 2 { out[String(fields[0]), default: []].append(String(fields[1])) }
        }
        return out
    }
    private static let primary = parse(AiKanaLatinPhraseTerms.data)
    static let spellings: [String: [String]] = {
        var words = primary
        for (key, values) in parse(AiKanaLatinPhraseTerms.commonData) {
            for value in values where !(words[key] ?? []).contains(value) { words[key, default: []].append(value) }
        }
        return words
    }()
    private static func makeIndex(_ words: [String: [String]]) -> [Character: [Term]] {
        var out: [Character: [Term]] = [:]
        for (reading, values) in words {
            let chars = Array(reading)
            guard let first = chars.first else { continue }
            out[first, default: []].append(Term(letters: chars, spellings: values, strict: chars.count < 4))
        }
        for key in Array(out.keys) { out[key]?.sort { $0.letters.count > $1.letters.count } }
        return out
    }
    private static let index = makeIndex(primary)
    private static let fullIndex = makeIndex(spellings)
    private static let particles = ["の", "を", "で", "に", "は", "が", "へ", "も", "と", "や", "から", "まで", "より", "なら"]
    private static let endings = particles + ["です", "だ", "する", "した", "して", "せってい", "せつぞく", "あぷり", "ばん", "よう", "たいおう"]
    private static func boundary(_ char: Character) -> Bool {
        char.unicodeScalars.allSatisfy { !CharacterSet.alphanumerics.contains($0) }
    }
    private static func isGlue(_ text: String) -> Bool {
        let key = normalized(text).filter { $0.unicodeScalars.contains { CharacterSet.alphanumerics.contains($0) } }
        return key.isEmpty || particles.contains(key) || ["です", "ます", "でした", "ました", "なら", "ので", "のに"].contains(key)
    }
    static func pieces(for input: String, includeCommon: Bool = false) -> [Piece] {
        guard !input.isEmpty, input.count <= 512 else { return [] }
        let original = Array(input)
        var chars: [Character] = [], origins: [Int] = []
        for (i, char) in original.enumerated() {
            for value in Self.normalized(String(char)) { chars.append(value); origins.append(i) }
        }
        var result: [Piece] = [], at = 0, copied = 0, matches = 0
        while at < chars.count {
            var found: Term?
            if at == 0 || origins[at] != origins[at - 1] {
                for term in (includeCommon ? fullIndex : index)[chars[at]] ?? [] {
                    let end = at + term.letters.count
                    guard end <= chars.count, Array(chars[at..<end]) == term.letters,
                          end == chars.count || origins[end] != origins[end - 1] else { continue }
                    if term.strict {
                        let before = String(chars[max(0, at - 4)..<at])
                        let after = String(chars[end..<min(chars.count, end + 8)])
                        let left = at == 0 || boundary(chars[at - 1]) ||
                            (term.letters.count >= 3 && particles.contains { before.hasSuffix($0) })
                        let right = end == chars.count || boundary(chars[end]) || endings.contains { after.hasPrefix($0) }
                        if !left || !right { continue }
                    }
                    found = term; break
                }
            }
            guard let term = found else { at += 1; continue }
            let begin = origins[at], end = origins[at + term.letters.count - 1] + 1
            if copied < begin { result.append(Piece(reading: String(original[copied..<begin]), spellings: [])) }
            result.append(Piece(reading: String(original[begin..<end]), spellings: term.spellings))
            copied = end; at += term.letters.count; matches += 1
            if matches > 128 { return [] }
        }
        guard matches > 0 else { return [] }
        if copied < original.count { result.append(Piece(reading: String(original[copied...]), spellings: [])) }
        return result
    }
    private static func surface(_ text: String, plan: [Piece]) -> [String] {
        var at = text.startIndex, result = [""]
        func asciiLetter(_ char: Character) -> Bool {
            char.unicodeScalars.count == 1 && char.unicodeScalars.allSatisfy {
                (65...90).contains($0.value) || (97...122).contains($0.value)
            }
        }
        for piece in plan where !piece.spellings.isEmpty {
            let hira = normalized(piece.reading)
            let kata = hira.applyingTransform(.hiraganaToKatakana, reverse: false) ?? hira
            var found: Range<String.Index>?
            for alias in [piece.reading, hira, kata] + piece.spellings {
                var begin = at
                while begin < text.endIndex, let range = text.range(of: alias, options: [.caseInsensitive, .widthInsensitive], range: begin..<text.endIndex) {
                    let ascii = alias.unicodeScalars.allSatisfy { $0.value < 128 }
                    let inside = ascii && ((range.lowerBound > text.startIndex && asciiLetter(text[text.index(before: range.lowerBound)])) ||
                        (range.upperBound < text.endIndex && asciiLetter(text[range.upperBound])))
                    if !inside {
                        if found == nil || range.lowerBound < found!.lowerBound { found = range }
                        break
                    }
                    begin = range.upperBound
                }
            }
            guard let range = found else { return [] }
            let prefix = String(text[at..<range.lowerBound])
            var next: [String] = []
            for before in result { for word in piece.spellings.prefix(2) where next.count < 4 { next.append(before + prefix + word) } }
            result = next; at = range.upperBound
        }
        return result.map { $0 + String(text[at...]) }
    }
    static func candidates(for reading: String, native: String? = nil, convert: (String) -> String) -> [String] {
        var combined: [String] = [], converted: [String: String] = [:]
        for includeCommon in [false, true] {
            let plan = pieces(for: reading, includeCommon: includeCommon)
            if plan.isEmpty { continue }
            if let native, native != reading {
                let aligned = surface(native, plan: plan)
                if !aligned.isEmpty { combined += aligned; continue }
            }
            var result = [""]
            for piece in plan {
            if piece.spellings.isEmpty {
                let value = converted[piece.reading] ?? {
                    if isGlue(piece.reading) { return piece.reading }
                    let value = convert(piece.reading)
                    return value.isEmpty ? piece.reading : value
                }()
                converted[piece.reading] = value
                result = result.map { $0 + value }
            } else {
                var next: [String] = []
                for prefix in result {
                    for spelling in piece.spellings.prefix(2) where next.count < 4 { next.append(prefix + spelling) }
                }
                result = next
            }
            }
            combined += result
        }
        var seen = Set<String>()
        return Array(combined.filter { !$0.isEmpty && seen.insert($0).inserted }.prefix(6))
    }
}
