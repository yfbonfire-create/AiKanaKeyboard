import Foundation

@main
struct InputBehaviorTests {
    static func main() {
        let pairs = ["[": "[]", "(": "()", "\"": "\"\"",
                     "「": "「」", "『": "『』", "（": "（）", "【": "【】", "{": "{}"]
        for (input, expected) in pairs {
            guard let insertion = AiKanaInputBehavior.pairInsertion(for: input) else {
                fatalError("Missing paired symbol: \(input)")
            }
            precondition(insertion.text == expected)
            precondition(insertion.cursorOffset == -1)
            precondition(AiKanaInputBehavior.pairInsertion(for: expected) == insertion)
            // Simulate textDocumentProxy's insertion and backward caret move.
            var characters = Array("前" + insertion.text + "後")
            let caret = 1 + insertion.text.count + insertion.cursorOffset
            characters.insert(contentsOf: Array("中"), at: caret)
            precondition(String(characters) == "前" + String(expected.first!) + "中" + String(expected.last!) + "後")
        }
        for symbol in ["@", "]", ")", "", "あ"] {
            precondition(AiKanaInputBehavior.pairInsertion(for: symbol) == nil)
        }
        let empty = AiKanaInputBehavior.labels(composition: "", insertedPairPending: false)
        precondition(empty.space == "空白" && empty.enter == "改行" && !empty.hasPendingInput)
        for reading in ["、", "。", "！", "？", "、、", "@", "かんじ", "かんじ、", "がっこう。"] {
            let labels = AiKanaInputBehavior.labels(composition: reading, insertedPairPending: false)
            precondition(labels.space == "無変換" && labels.enter == "確定" && labels.hasPendingInput,
                         "Pending literal input must not become newline: \(reading)")
        }
        let pair = AiKanaInputBehavior.labels(composition: "", insertedPairPending: true)
        precondition(pair.space == "無変換" && pair.enter == "確定" && pair.hasPendingInput)
        for literal in ["、", "。", "！？", "@", "[]", "\"\"", "😊"] {
            precondition(AiKanaInputBehavior.isLiteralOnly(literal))
        }
        for reading in ["", "かんじ", "かんじ、", "にほんご。", "123", "ABC"] {
            precondition(!AiKanaInputBehavior.isLiteralOnly(reading))
        }
        // Modifier behavior stays intact; the @ key keeps its original directions.
        let voiced = ["は": "ば", "か": "が"]
        let semi = ["は": "ぱ"]
        let small = ["あ": "ぁ"]
        let symbols = KanaModifierChoices.make(for: nil, voiced: voiced, semiVoiced: semi, small: small)
        precondition(symbols.title == "@")
        precondition(symbols.options == ["@", "[]", "\"\"", "()", ""])
        let ha = KanaModifierChoices.make(for: "は", voiced: voiced, semiVoiced: semi, small: small)
        precondition(ha.source == "は" && ha.options[1] == "ば" && ha.options[3] == "ぱ")
        let a = KanaModifierChoices.make(for: "あ", voiced: voiced, semiVoiced: semi, small: small)
        precondition(a.options[2] == "ぁ")
        for (source, expected) in [("う", "ゔ"), ("ウ", "ヴ"), ("カ", "ガ"), ("ワ", "ヷ")] {
            let options = KanaModifierChoices.make(for: source, voiced: voiced, semiVoiced: semi, small: small)
            precondition(options.options[1] == expected)
        }
        for source in ["（", "(", "[", "「", "【"] {
            let choices = AiKanaInputBehavior.bracketCandidates(for: source)
            precondition(choices.first == source && choices.contains("『") && choices.contains("〈"))
            precondition(choices.allSatisfy { $0.count == 1 })
        }
        for source in ["）", ")", "]", "」", "】"] {
            let choices = AiKanaInputBehavior.bracketCandidates(for: source)
            precondition(choices.first == source && choices.contains("』") && choices.contains("〉"))
            precondition(choices.allSatisfy { $0.count == 1 })
        }
        precondition(AiKanaInputBehavior.bracketCandidates(for: "[]").contains("【】"))
        precondition(AiKanaInputBehavior.bracketCandidates(for: "あ").isEmpty)
        print("INPUT_EDITING_RULES_PASS: pairs, inner caret, literal confirmation, raw-input labels and kana modifiers")
    }
}

