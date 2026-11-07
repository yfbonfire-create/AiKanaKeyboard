import Foundation

/// Direction order is center, left, up, right, down (same as kana flicks).
/// Nil source means inserting symbols; a source means replacing that kana.
struct KanaModifierChoices {
    let title: String
    let options: [String]
    let source: String?

    static func make(for source: String?, voiced: [String: String],
                     semiVoiced: [String: String], small: [String: String]) -> Self {
        guard let source else { return symbols }
        let base = voiced.first(where: { $0.value == source })?.key
            ?? semiVoiced.first(where: { $0.value == source })?.key
            ?? small.first(where: { $0.value == source })?.key
            ?? source
        let little = small[base] ?? ""
        let voicedValue = voiced[base] ?? ""
        let semiValue = semiVoiced[base] ?? ""
        guard !little.isEmpty || !voicedValue.isEmpty || !semiValue.isEmpty else { return symbols }
        var variants = [base]
        for value in [little, voicedValue, semiValue] where !value.isEmpty && !variants.contains(value) {
            variants.append(value)
        }
        let position = variants.firstIndex(of: source) ?? 0
        let next = variants[(position + 1) % variants.count]
        let title = (!little.isEmpty ? "小" : "") + (!voicedValue.isEmpty ? "゛" : "") + (!semiValue.isEmpty ? "゜" : "")
        return Self(title: title, options: [next, voicedValue, little, semiValue, base], source: source)
    }

    private static var symbols: Self {
        Self(title: "@", options: ["@", "[", "\"", "(", ""], source: nil)
    }
}
