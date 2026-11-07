import Foundation

/// Stable control identities: a display-label change must never change an action.
enum AiKanaKeyboardInteraction {
    enum InputMode: CaseIterable {
        case japanese, english, symbols
        var next: InputMode {
            switch self {
            case .japanese: return .english
            case .english: return .symbols
            case .symbols: return .japanese
            }
        }
    }

    enum Action { case commit, space, nextMode }
    static func action(identifier: String?) -> Action? {
        switch identifier {
        case "inputCommit": return .commit
        case "inputSpace": return .space
        case "inputMode": return .nextMode
        default: return nil
        }
    }

    static func kanaRows(space: String, enter: String) -> [[String]] {
        [
            ["定型文", "あ", "か", "さ", "⌫"],
            ["←", "た", "な", "は", "→"],
            ["⚙", "ま", "や", "ら", space],
            ["あA1", "゛小", "わ", "、。", enter]
        ]
    }

    /// Commit raw and converted text through the SAME host edit operation.
    /// 2.9.2 skipped insertText when value == markedText and relied solely on
    /// unmarkText. A host that does not finalize that notification needs another
    /// input action. Explicit insertion replaces the active composition first;
    /// unmark is cleanup, not the only signal that the user confirmed.
    /// Do not unmark before insertion (that would append a duplicate reading),
    /// re-mark, insert a dummy space, delete surrounding text, or retry later.
    static func commit(value: String, markedText: String?,
                       insert: (String) -> Void, unmark: () -> Void) {
        if markedText != nil {
            if !value.isEmpty { insert(value) }
            unmark()
        } else if !value.isEmpty {
            insert(value)
        }
    }
}
