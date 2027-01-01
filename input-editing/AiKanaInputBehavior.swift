import Foundation

/// Input actions are based on pending input, not whether Mozc has a conversion.
/// Kept independent of UIKit so the same rules can be regression-tested in CI.
enum AiKanaInputBehavior {
    struct Labels: Equatable {
        let space: String
        let enter: String
        let hasPendingInput: Bool
    }

    struct PairInsertion: Equatable {
        let text: String
        let cursorOffset: Int
    }

    static func labels(composition: String, insertedPairPending: Bool) -> Labels {
        let pending = !composition.isEmpty || insertedPairPending
        return Labels(space: pending ? "無変換" : "空白",
                      enter: pending ? "確定" : "改行",
                      hasPendingInput: pending)
    }

    /// Supports the @ key's existing [, double-quote and ( flick directions.
    /// Accept either an opening symbol or the paired label shown in the popup.
    static func pairInsertion(for symbol: String) -> PairInsertion? {
        let pairs = [("[", "]"), ("(", ")"), ("\"", "\""),
                     ("「", "」"), ("『", "』"), ("（", "）"),
                     ("【", "】"), ("{", "}"), ("〈", "〉")]
        for (opening, closing) in pairs where symbol == opening || symbol == opening + closing {
            return PairInsertion(text: opening + closing, cursorOffset: -closing.count)
        }
        return nil
    }

    static func bracketCandidates(for input: String) -> [String] {
        let pairs = ["()", "（）", "「」", "『』", "【】", "〔〕", "［］", "[]",
                "｛｝", "{}", "〈〉", "《》", "＜＞", "<>", "〖〗", "〘〙", "〚〛",
                "“”", "‘’", "\"\"", "''"]
        var choices: [String] = []
        if pairs.contains(input) { choices = pairs }
        else if input.count == 1 {
            if pairs.contains(where: { String($0.first!) == input }) {
                choices = pairs.map { String($0.first!) }
            } else if pairs.contains(where: { String($0.last!) == input }) {
                choices = pairs.map { String($0.last!) }
            }
        }
        guard !choices.isEmpty else { return [] }
        var seen = Set<String>()
        return ([input] + choices).filter { seen.insert($0).inserted }
    }

    /// Punctuation and other stand-alone symbols must not be sent to conversion
    /// or synonym lookup. They still require explicit confirmation.
    static func isLiteralOnly(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        let meaningful = CharacterSet.letters.union(.decimalDigits)
        return text.unicodeScalars.allSatisfy { !meaningful.contains($0) }
    }
}

