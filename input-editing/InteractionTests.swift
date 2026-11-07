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
        for value in ["、", "。", "！？", "かんじ", "かんじ、", "@", "😊", "👨‍👩‍👧‍👦", "か\u{3099}"] {
            var actions: [String] = []
            AiKanaKeyboardInteraction.commit(value: value, markedText: value,
                insert: { actions.append("insert:" + $0) }, unmark: { actions.append("unmark") })
            precondition(actions == ["insert:" + value, "unmark"],
                         "A single user tap must explicitly insert the raw value before cleanup: \(value)")
        }
        var converted: [String] = []
        AiKanaKeyboardInteraction.commit(value: "漢字", markedText: "かんじ",
            insert: { converted.append("insert:" + $0) }, unmark: { converted.append("unmark") })
        precondition(converted == ["insert:漢字", "unmark"])
        var direct: [String] = []
        AiKanaKeyboardInteraction.commit(value: "あ", markedText: nil,
            insert: { direct.append($0) }, unmark: { direct.append("unexpected") })
        precondition(direct == ["あ"])
        var emptyPair: [String] = []
        AiKanaKeyboardInteraction.commit(value: "", markedText: nil,
            insert: { emptyPair.append($0) }, unmark: { emptyPair.append("unmark") })
        precondition(emptyPair.isEmpty, "Confirming an already-inserted quote pair must not insert text")
        var emptyMarked: [String] = []
        AiKanaKeyboardInteraction.commit(value: "", markedText: "",
            insert: { emptyMarked.append($0) }, unmark: { emptyMarked.append("unmark") })
        precondition(emptyMarked == ["unmark"])
        print("COMPACT_INTERACTION_PASS: exact 4x5 layout, mode cycle and stable actions")
        print("RAW_COMMIT_EXPLICIT_INSERT_PASS: one insertion followed by unmark, including identical text and Unicode")
    }
}
