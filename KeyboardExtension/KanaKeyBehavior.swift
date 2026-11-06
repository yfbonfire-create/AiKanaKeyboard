import Foundation

enum KanaKeyBehavior {
    /// Tap cycling for the "゛小" key: small kana comes first where supported,
    /// then dakuten and handakuten, and finally the original kana.
    static func nextVariant(
        of value: String,
        voiced: [String: String],
        semiVoiced: [String: String],
        small: [String: String]
    ) -> String? {
        let base = voiced.first(where: { $0.value == value })?.key
            ?? semiVoiced.first(where: { $0.value == value })?.key
            ?? small.first(where: { $0.value == value })?.key
            ?? value
        var options = [base]
        for dictionary in [small, voiced, semiVoiced] {
            if let variant = dictionary[base], !options.contains(variant) {
                options.append(variant)
            }
        }
        guard options.count > 1,
              let index = options.firstIndex(of: value) else { return nil }
        return options[(index + 1) % options.count]
    }

    // Tap: 、 / left: 。 / up: ？ / right: 。 / down: ！
    static let punctuationFlick = ["、", "。", "？", "。", "！"]
}
