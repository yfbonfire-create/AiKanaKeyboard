import Foundation

@main
struct KanaBehaviorTests {
    static func main() {
        let voiced = ["か": "が", "つ": "づ", "は": "ば"]
        let semiVoiced = ["は": "ぱ"]
        let small = ["あ": "ぁ", "つ": "っ", "や": "ゃ"]
        func cycle(_ initial: String, _ expected: [String]) {
            var value = initial
            for next in expected {
                value = KanaKeyBehavior.nextVariant(
                    of: value, voiced: voiced, semiVoiced: semiVoiced, small: small
                ) ?? ""
                precondition(value == next, "\(initial) cycle expected \(next), got \(value)")
            }
        }
        cycle("か", ["が", "か"])
        cycle("は", ["ば", "ぱ", "は"])
        cycle("あ", ["ぁ", "あ"])
        cycle("つ", ["っ", "づ", "つ"])
        cycle("や", ["ゃ", "や"])
        precondition(KanaKeyBehavior.punctuationFlick == ["、", "。", "？", "〜", "！"])
        precondition(KanaKeyBehavior.directionIndex(dx: 0, dy: 40) == 4, "Down flick incorrectly mapped")
        precondition(KanaKeyBehavior.directionIndex(dx: 8, dy: 36) == 4, "Diagonal down incorrectly mapped")
        precondition(KanaKeyBehavior.directionIndex(dx: 0, dy: -40) == 2, "Up flick incorrectly mapped")
        precondition(KanaKeyBehavior.directionIndex(dx: -35, dy: 4) == 1, "Left flick incorrectly mapped")
        precondition(KanaKeyBehavior.directionIndex(dx: 35, dy: 4) == 3, "Right flick incorrectly mapped")
        precondition(KanaKeyBehavior.directionIndex(dx: 3, dy: 4) == 0, "Small movement should be a tap")

        print("Kana small/voiced cycling and punctuation smoke tests passed")
    }
}
