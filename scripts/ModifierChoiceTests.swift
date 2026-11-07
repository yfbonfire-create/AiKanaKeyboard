import Foundation

@main
struct ModifierChoiceTests {
    static func main() {
        let voiced = ["か": "が", "つ": "づ", "は": "ば"]
        let semi = ["は": "ぱ"]
        let small = ["あ": "ぁ", "つ": "っ", "や": "ゃ"]
        func choices(_ text: String?) -> KanaModifierChoices {
            KanaModifierChoices.make(for: text, voiced: voiced, semiVoiced: semi, small: small)
        }
        precondition(choices(nil).title == "@")
        precondition(choices("A").title == "@")
        precondition(choices("あ").options == ["ぁ", "", "ぁ", "", "あ"])
        precondition(choices("ぁ").options[0] == "あ")
        precondition(choices("は").options == ["ば", "ば", "", "ぱ", "は"])
        precondition(choices("ば").options[0] == "ぱ")
        precondition(choices("ぱ").options[0] == "は")
        precondition(choices("つ").options == ["っ", "づ", "っ", "", "つ"])
        precondition(choices("が").options[0] == "か")
        print("Modifier cross choices and @ fallback passed")
    }
}
