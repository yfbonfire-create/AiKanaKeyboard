import Foundation

@main
struct InteractionTests {
    static func main() {
        let rows = AiKanaKeyboardInteraction.kanaRows(space: "空白", enter: "改行")
        precondition(rows.count == 4 && rows.allSatisfy { $0.count == 5 })
        precondition(rows[1] == ["←", "た", "な", "は", "→"])
        precondition(rows[2][3] == "ら" && rows[2][4] == "空白")
        precondition(rows[3][3] == "、。" && rows[3][4] == "改行")
        precondition(rows.flatMap { $0 }.filter { $0 == "あA1" }.count == 1)
        let pending = AiKanaKeyboardInteraction.kanaRows(space: "無変換", enter: "確定")
        precondition(pending[2][4] == "無変換" && pending[3][4] == "確定")
        var mode = AiKanaKeyboardInteraction.InputMode.japanese
        mode = mode.next; precondition(mode == .english)
        mode = mode.next; precondition(mode == .symbols)
        mode = mode.next; precondition(mode == .japanese)
        precondition(AiKanaKeyboardInteraction.action(identifier: "inputCommit") == .commit)
        precondition(AiKanaKeyboardInteraction.action(identifier: "inputSpace") == .space)
        precondition(AiKanaKeyboardInteraction.action(identifier: "inputMode") == .nextMode)
        for value in ["、", "。", "！？", "かんじ", "かんじ、", "@", "😊"] {
            var actions: [String] = []
            AiKanaKeyboardInteraction.commit(value: value, markedText: value,
                insert: { actions.append("insert:" + $0) }, unmark: { actions.append("unmark") })
            precondition(actions == ["unmark"], "Raw input must commit in one operation: \(value)")
        }
        var converted: [String] = []
        AiKanaKeyboardInteraction.commit(value: "漢字", markedText: "かんじ",
            insert: { converted.append("insert:" + $0) }, unmark: { converted.append("unmark") })
        precondition(converted == ["insert:漢字", "unmark"])
        var direct: [String] = []
        AiKanaKeyboardInteraction.commit(value: "あ", markedText: nil,
            insert: { direct.append($0) }, unmark: { direct.append("unexpected") })
        precondition(direct == ["あ"])
        print("COMPACT_INTERACTION_PASS: exact 4x5 layout, mode cycle, stable actions and one-operation raw commit")
    }
}
