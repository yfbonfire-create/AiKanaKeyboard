import Foundation

/// Reads UTF-8 tab-separated reading/candidate pairs bundled in the keyboard extension.
/// This is a small bootstrap lexicon; a licensed large dictionary can replace the TSV later.
enum AiKanaLexicon {
    static func load() -> [String: [String]] {
        guard let url = Bundle.main.url(forResource: "lexicon", withExtension: "tsv"),
              let contents = try? String(contentsOf: url, encoding: .utf8) else {
            return [:]
        }
        var dictionary: [String: [String]] = [:]
        for line in contents.split(whereSeparator: \.isNewline) {
            if line.hasPrefix("#") { continue }
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard fields.count >= 2 else { continue }
            let reading = String(fields[0]).trimmingCharacters(in: .whitespacesAndNewlines)
            let candidate = String(fields[1]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !reading.isEmpty, !candidate.isEmpty else { continue }
            if !(dictionary[reading] ?? []).contains(candidate) {
                dictionary[reading, default: []].append(candidate)
            }
        }
        return dictionary
    }
}
