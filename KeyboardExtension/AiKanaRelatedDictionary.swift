import Foundation
import SQLite3

/// Read-only lookups. The keyboard controller calls these on its UI thread.
enum AiKanaRelatedDictionary {
    private final class Index {
        private let database: OpaquePointer
        private let statement: OpaquePointer
        private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

        init?(resource: String, query: String) {
            guard let url = Bundle(for: Index.self).url(forResource: resource, withExtension: "sqlite") else {
                return nil
            }
            var database: OpaquePointer?
            let status = sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY, nil)
            guard status == SQLITE_OK, let database else {
                sqlite3_close(database)
                return nil
            }
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, let statement else {
                sqlite3_finalize(statement)
                sqlite3_close(database)
                return nil
            }
            self.database = database
            self.statement = statement
        }

        deinit {
            sqlite3_finalize(statement)
            sqlite3_close(database)
        }

        func lookup(_ key: String, limit: Int) -> [String] {
            defer { sqlite3_reset(statement); sqlite3_clear_bindings(statement) }
            guard sqlite3_bind_text(statement, 1, key, -1, Self.transient) == SQLITE_OK,
                  sqlite3_bind_int(statement, 2, Int32(limit)) == SQLITE_OK else { return [] }
            var words: [String] = []
            while sqlite3_step(statement) == SQLITE_ROW {
                if let word = sqlite3_column_text(statement, 0) {
                    words.append(String(cString: word))
                }
            }
            return words
        }
    }

    private static let fullWords = Index(resource: "MozcFull", query: """
        SELECT word FROM words WHERE reading=?1 ORDER BY cost, word LIMIT ?2
        """)
    private static let fullPrefix = Index(resource: "MozcFull", query: """
        SELECT word FROM words WHERE reading>?1 AND reading<?1||char(1114111)
        GROUP BY word ORDER BY min(cost), min(length(reading)), word LIMIT ?2
        """)

    static func exactWords(for input: String) -> [String] {
        guard let key = kanaReading(input) else { return [] }
        var seen = Set<String>()
        let words = (fullWords?.lookup(key, limit: 80) ?? []) + (wordReadings?.lookup(key, limit: 40) ?? [])
        return words.filter { seen.insert($0).inserted }
    }

    static func predictions(for input: String) -> [String] {
        guard let key = kanaReading(input), (2...24).contains(key.count) else { return [] }
        return fullPrefix?.lookup(key, limit: 16) ?? []
    }

    private static let wordnet = Index(resource: "WordNet", query: """
        SELECT target.word FROM aliases AS source
        JOIN members AS target ON source.group_id=target.group_id
        WHERE source.source=?1 AND target.word<>source.lemma AND target.word<>?1
        GROUP BY target.word
        ORDER BY max(source.frequency) DESC, max(target.frequency) DESC, count(*) DESC,
                 length(target.word), target.word
        LIMIT ?2
        """)
    private static let wordReadings = Index(resource: "WordNet", query: """
        SELECT word FROM readings WHERE reading=?1 ORDER BY word<>?1 DESC, length(word), word LIMIT ?2
        """)
    private static let rewriteIndex = Index(resource: "SimplePPDB", query: """
        SELECT replacement FROM rewrites WHERE source=?1 ORDER BY score DESC, replacement LIMIT ?2
        """)
    private static let latin = Index(resource: "MozcLatin", query: """
        SELECT word FROM spellings WHERE reading=?1 ORDER BY cost, length(word), word LIMIT ?2
        """)

    private static let nameQuery = """
        SELECT word FROM names WHERE reading=?1 ORDER BY priority DESC, length(word), word LIMIT ?2
        """
    private static let names = Index(resource: "JMnedict", query: nameQuery)
    private static let geography = Index(resource: "Gazetteer", query: nameQuery)
    private static let people = Index(resource: "People", query: """
        SELECT word FROM names WHERE reading=?1 ORDER BY tier, cost, word LIMIT ?2
        """)
    private static let peoplePrefix = Index(resource: "People", query: """
        SELECT word FROM names WHERE reading>?1 AND reading<?1||char(1114111)
        ORDER BY tier, cost, length(reading), word LIMIT ?2
        """)

    static func personNames(for input: String) -> [String] {
        guard let key = kanaReading(input), key.count >= 2 else { return [] }
        return people?.lookup(key, limit: 80) ?? []
    }

    static func personPredictions(for input: String) -> [String] {
        guard let key = kanaReading(input), (3...24).contains(key.count) else { return [] }
        return peoplePrefix?.lookup(key, limit: 8) ?? []
    }

    private static func kanaReading(_ input: String) -> String? {
        guard !input.isEmpty, input.count <= 64 else { return nil }
        let normalized = input.precomposedStringWithCompatibilityMapping
        let scalars = normalized.unicodeScalars.map { scalar in
            (0x30A1...0x30F6).contains(scalar.value) || scalar.value == 0x30FD || scalar.value == 0x30FE
                ? UnicodeScalar(scalar.value - 0x60)! : scalar
        }
        guard scalars.allSatisfy({ (0x3041...0x3096).contains($0.value) ||
            [0x30FC, 0x309D, 0x309E].contains($0.value) }) else { return nil }
        return String(String.UnicodeScalarView(scalars))
    }

    private static func related(_ index: Index?, sources: [String], excluding: Set<String>, limit: Int) -> [String] {
        guard let index, limit > 0 else { return [] }
        var seen = excluding
        var words: [String] = []
        // Favor the original reading and the highest-ranked conversion spellings.
        var lookedUp = Set<String>()
        for source in sources.prefix(12) {
            let key = source.precomposedStringWithCanonicalMapping
            guard lookedUp.insert(key).inserted else { continue }
            for word in index.lookup(key, limit: 100) where seen.insert(word).inserted {
                words.append(word)
                if words.count == limit { return words }
            }
        }
        return words
    }

    static func synonyms(sources: [String], excluding: Set<String>, limit: Int) -> [String] {
        related(wordnet, sources: sources, excluding: excluding, limit: limit)
    }

    static func paraphrases(sources: [String], excluding: Set<String>, limit: Int) -> [String] {
        related(rewriteIndex, sources: sources, excluding: excluding, limit: limit)
    }

    static func latinSpellings(for input: String) -> [String] {
        guard let key = kanaReading(input), key.count >= 2 else { return [] }
        return latin?.lookup(key, limit: 16) ?? []
    }

    static func properNames(for input: String) -> [String] {
        guard let key = kanaReading(input), key.count >= 2 else { return [] }
        let official = geography?.lookup(key, limit: 32) ?? []
        let extra = names?.lookup(key, limit: 120) ?? []
        var seen = Set<String>()
        return (official + extra).filter { seen.insert($0).inserted }
    }

    private static let frequentMistakes: [String: [String]] = [
        "こんにちわ": ["こんにちは"],
        "こんばんわ": ["こんばんは"],
        "ふいんき": ["雰囲気"],
        "しゅみれーしょん": ["シミュレーション"],
        "こみゅにけーしょん": ["コミュニケーション"],
        "おねがしま": ["お願いします"],
        "ありがとごさいます": ["ありがとうございます"]
    ]
    private static let variants = ["かが", "きぎ", "くぐ", "けげ", "こご", "さざ", "しじ", "すず",
        "せぜ", "そぞ", "ただ", "ちぢ", "つづっ", "てで", "とど", "はばぱ", "ひびぴ",
        "ふぶぷ", "へべぺ", "ほぼぽ", "やゃ", "ゆゅ", "よょ", "あぁ", "いぃ", "うぅ", "えぇ", "おぉ"]

    static func corrections(for input: String, excluding: Set<String>) -> [String] {
        guard let key = kanaReading(input), (3...12).contains(key.count) else { return [] }
        var seen = excluding
        if let common = frequentMistakes[key] {
            return common
        }
        // A known reading may be an unusual name. Keep the correction lane quiet in that case.
        guard (fullWords?.lookup(key, limit: 1) ?? []).isEmpty,
              (wordReadings?.lookup(key, limit: 1) ?? []).isEmpty,
              (geography?.lookup(key, limit: 1) ?? []).isEmpty,
              (names?.lookup(key, limit: 1) ?? []).isEmpty else { return [] }
        let letters = Array(key)
        var guesses: [String] = []
        for index in letters.indices {
            if index + 1 < letters.count, letters[index] != letters[index + 1] {
                var swapped = letters
                swapped.swapAt(index, index + 1)
                guesses.append(String(swapped))
            }
            // A repeated or extra kana is one common flick-input mistake.
            var deleted = letters
            deleted.remove(at: index)
            guesses.append(String(deleted))
            if let group = variants.first(where: { $0.contains(letters[index]) }) {
                for replacement in group where replacement != letters[index] {
                    var changed = letters
                    changed[index] = replacement
                    guesses.append(String(changed))
                }
            }
        }
        // Missing small kana, long vowels and nasal sounds.
        for index in 0...letters.count {
            for kana in ["っ", "ん", "ー", "ゃ", "ゅ", "ょ"] {
                var inserted = letters
                inserted.insert(Character(kana), at: index)
                guesses.append(String(inserted))
            }
        }
        var results: [String] = []
        var tried = Set<String>()
        for guess in guesses where tried.insert(guess).inserted {
            let words = (fullWords?.lookup(guess, limit: 2) ?? []) +
                (wordReadings?.lookup(guess, limit: 2) ?? []) +
                (latin?.lookup(guess, limit: 2) ?? []) +
                (geography?.lookup(guess, limit: 1) ?? [])
            for word in words where seen.insert(word).inserted {
                results.append(word)
                if results.count == 8 { return results }
            }
        }
        return results
    }
}

