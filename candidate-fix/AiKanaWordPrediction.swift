import UIKit

/// Offline English completion and optional spelling suggestions.
final class AiKanaWordPrediction {
    private let queue = DispatchQueue(label: "jp.aikana.english-completion", qos: .userInitiated)
    private let lock = NSLock()
    private var generation: UInt64 = 0
    private var checker: UITextChecker? // Accessed only on queue, lazily created.
    private struct Results {
        var completions: [String] = []
        var corrections: [String] = []
    }

    private var cache: [String: Results] = [:] // Main-thread owned.
    private var pending: String?
    private static let common = "hello help helpful helping thank thanks thankful welcome please good great morning night today tomorrow yesterday meeting message keyboard application apple android download upload update computer music video file folder settings search service support example information internet network online offline language English Japanese happy birthday coffee beautiful because before after about address business button cancel change check clear close complete continue create current date delete document email enjoy every favorite find first friend from game home important input install last later learn left letter library local look love make many more most move name need next nice number open other people phone photo play playlist point press problem program project question quick read really receive right same save school select send server share should small software sound special start stop store student system table take test text their there these they thing think time together touch type under use value version view want week what when where which while white window with word work world write would year your yourself".split(separator: " ").map(String.init)

    private static let commonMisspellings = [
        "adn": "and", "adress": "address", "becuase": "because", "beleive": "believe",
        "definately": "definitely", "enviroment": "environment", "freind": "friend",
        "goverment": "government", "grammer": "grammar", "helo": "hello",
        "langauge": "language", "neccessary": "necessary", "occured": "occurred",
        "recieve": "receive", "seperate": "separate", "teh": "the",
        "thier": "their", "tommorow": "tomorrow", "writting": "writing"
    ]
    private static let vocabulary = AiKanaLatinCandidates.allSpellings + common
    private static let knownWords = Set(vocabulary.map { $0.lowercased() })

    static func isLetter(_ text: String) -> Bool {
        text.unicodeScalars.count == 1 && text.unicodeScalars.allSatisfy {
            (65...90).contains($0.value) || (97...122).contains($0.value)
        }
    }
    static func isWord(_ text: String) -> Bool {
        !text.isEmpty && text.count <= 64 && text.unicodeScalars.allSatisfy {
            (65...90).contains($0.value) || (97...122).contains($0.value) || $0 == "'" || $0 == "-"
        }
    }
    static func casing(_ word: String, like reading: String) -> String {
        if reading.count > 1 && reading == reading.uppercased() { return word.uppercased() }
        if reading.first?.isUppercase == true, let first = word.first, first.isLowercase {
            return String(first).uppercased() + word.dropFirst()
        }
        return word
    }
    static func suggestions(reading: String, system: [String], learned: [String: [String: Int]]) -> [String] {
        guard isWord(reading), reading.count >= 2 else { return [reading] }
        let prefix = reading.lowercased()
        let matches = (common + AiKanaLatinCandidates.allSpellings)
            .filter { $0.lowercased().hasPrefix(prefix) && $0.count > reading.count }
        var personal: [String: Int] = [:]
        for (key, words) in learned where key.lowercased().hasPrefix(prefix) {
            for (value, count) in words where value.lowercased().hasPrefix(prefix) && count > 0 {
                personal[value] = max(personal[value] ?? 0, count)
            }
        }
        let ranked = personal.keys.sorted {
            let a = personal[$0] ?? 0, b = personal[$1] ?? 0
            return a == b ? $0 < $1 : a > b
        }.prefix(12)
        var seen: Set<String> = [reading]
        var result = [reading] // Confirm NEVER silently completes a word.
        for value in Array(ranked) + system + matches {
            guard value.lowercased().hasPrefix(prefix), value.count <= 96 else { continue }
            let choice = casing(value, like: reading)
            if seen.insert(choice).inserted { result.append(choice) }
            if result.count >= 80 { break }
        }
        return result
    }
    static func spellingSuggestions(reading: String, system: [String]) -> [String] {
        guard isWord(reading), reading.count >= 3, reading.count <= 32 else { return [] }
        let key = reading.lowercased()
        guard !knownWords.contains(key) else { return [] }
        let knownCorrection = commonMisspellings[key].map { [$0] } ?? []
        var seen: Set<String> = [key]
        var result: [String] = []
        let nearby = (knownCorrection.isEmpty && system.isEmpty ? vocabulary : []).filter { word in
            let lower = word.lowercased()
            return !lower.hasPrefix(key) && isOneEditAway(key, lower)
        }.sorted { a, b in
            let left = common.firstIndex(of: a.lowercased()) ?? Int.max
            let right = common.firstIndex(of: b.lowercased()) ?? Int.max
            return left == right ? a < b : left < right
        }
        for word in knownCorrection + system + nearby {
            let lower = word.lowercased()
            // Completions have their own lane. Only offer single-word corrections.
            guard isWord(word), !lower.hasPrefix(key), seen.insert(lower).inserted else { continue }
            let spelling = common.contains(lower) ? lower : word
            result.append(casing(spelling, like: reading))
            if result.count == 8 { break }
        }
        return result
    }

    private static func isOneEditAway(_ first: String, _ second: String) -> Bool {
        let a = Array(first), b = Array(second)
        guard abs(a.count - b.count) <= 1 else { return false }
        var i = 0
        while i < min(a.count, b.count), a[i] == b[i] { i += 1 }
        if a.count < b.count { return Array(a.dropFirst(i)) == Array(b.dropFirst(i + 1)) }
        if a.count > b.count { return Array(a.dropFirst(i + 1)) == Array(b.dropFirst(i)) }
        guard i < a.count else { return false }
        if Array(a.dropFirst(i + 1)) == Array(b.dropFirst(i + 1)) { return true }
        return i + 1 < a.count && a[i] == b[i + 1] && a[i + 1] == b[i]
            && Array(a.dropFirst(i + 2)) == Array(b.dropFirst(i + 2))
    }

    func cached(_ reading: String) -> [String] {
        cache[reading.lowercased()]?.completions ?? []
    }

    func corrections(for reading: String) -> [String] {
        Self.spellingSuggestions(reading: reading, system: cache[reading.lowercased()]?.corrections ?? [])
    }
    func cancel() {
        precondition(Thread.isMainThread)
        lock.lock(); generation &+= 1; lock.unlock()
        pending = nil
    }
    private func isCurrent(_ token: UInt64) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return generation == token
    }
    func request(_ reading: String, completion: @escaping (String) -> Void) {
        precondition(Thread.isMainThread)
        guard Self.isWord(reading), reading.count >= 2 else { return }
        let key = reading.lowercased()
        guard cache[key] == nil, pending != key else { return }
        cancel()
        pending = key
        lock.lock(); let token = generation; lock.unlock()
        queue.asyncAfter(deadline: .now() + 0.04) { [weak self] in
            guard let self, self.isCurrent(token) else { return }
            let values = autoreleasepool {
                if self.checker == nil { self.checker = UITextChecker() }
                let languages = UITextChecker.availableLanguages
                let language = languages.contains("en_US") ? "en_US" : languages.first { $0.hasPrefix("en") }
                guard let checker = self.checker, let language else { return Results() }
                let range = NSRange(location: 0, length: (key as NSString).length)
                let completions = Array((checker.completions(forPartialWordRange: range,
                    in: key, language: language) ?? []).prefix(64))
                guard (3...32).contains(key.count), !Self.knownWords.contains(key) else {
                    return Results(completions: completions)
                }
                let misspelling = checker.rangeOfMisspelledWord(in: key, range: range,
                    startingAt: 0, wrap: false, language: language)
                let corrections = misspelling == range
                    ? Array((checker.guesses(forWordRange: range, in: key, language: language) ?? []).prefix(24))
                    : []
                return Results(completions: completions, corrections: corrections)
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isCurrent(token) else { return }
                if self.cache.count >= 24 { self.cache.removeAll(keepingCapacity: true) }
                self.cache[key] = values
                self.pending = nil
                completion(reading)
            }
        }
    }
}
