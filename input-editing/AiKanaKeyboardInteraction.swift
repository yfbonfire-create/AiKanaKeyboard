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

    /// The raw reading is already in the host's marked range. Re-marking it
    /// immediately before unmarkText can leave a delayed host update pending.
    /// Unchanged input needs only unmarkText; conversion replaces that range.
    static func commit(value: String, markedText: String?,
                       insert: (String) -> Void, unmark: () -> Void) {
        if let markedText {
            if value != markedText { insert(value) }
            unmark()
        } else if !value.isEmpty {
            insert(value)
        }
    }
}
