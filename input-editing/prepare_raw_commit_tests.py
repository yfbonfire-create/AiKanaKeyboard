#!/usr/bin/env python3
"""Extend the existing UIKit harness with raw-commit regressions.

The delayed proxy is a deliberate fault-injection fixture, not an assertion
about every iOS app. It exposes the old unmark-only branch without a device.
"""
from pathlib import Path

root = Path(__file__).resolve().parent.parent
path = root / '.ui-harness/InteractionUITests.swift'
text = path.read_text()
assert 'final class InteractionUITests' in text
assert 'final class RawCommitRegressionTests' not in text
text += r'''

@MainActor
final class QueuedCommitProxy: NSObject, UITextDocumentProxy {
    let textView = UITextView()
    var pending: [() -> Void] = []
    var onChange: (() -> Void)?
    var insertions: [String] = []
    var unmarkCalls = 0
    var requireExplicitInsertion = true
    private var insertedSinceMark = false
    var documentIdentifier = UUID()
    var documentInputMode: UITextInputMode? { textView.textInputMode }
    var hasText: Bool { textView.hasText }
    var documentContextBeforeInput: String? {
        let text = textView.text as NSString
        return text.substring(to: min(text.length, textView.selectedRange.location))
    }
    var documentContextAfterInput: String? {
        let text = textView.text as NSString
        return text.substring(from: min(text.length, NSMaxRange(textView.selectedRange)))
    }
    var selectedText: String? {
        textView.selectedRange.length == 0 ? nil :
            (textView.text as NSString).substring(with: textView.selectedRange)
    }
    func insertText(_ value: String) {
        pending.append { [self] in
            insertions.append(value)
            insertedSinceMark = true
            textView.insertText(value)
            onChange?()
        }
    }
    func deleteBackward() {
        pending.append { [self] in textView.deleteBackward(); onChange?() }
    }
    func setMarkedText(_ value: String, selectedRange: NSRange) {
        pending.append { [self] in
            insertedSinceMark = false
            textView.setMarkedText(value, selectedRange: selectedRange)
            onChange?()
        }
    }
    func unmarkText() {
        pending.append { [self] in
            unmarkCalls += 1
            // Fault injection: do not finalize an unchanged composition solely
            // on an unmark notification. A real insert operation is required.
            if requireExplicitInsertion && !insertedSinceMark && textView.markedTextRange != nil {
                return
            }
            textView.unmarkText()
            onChange?()
        }
    }
    func adjustTextPosition(byCharacterOffset offset: Int) {
        pending.append { [self] in
            guard let selected = textView.selectedTextRange,
                  let point = textView.position(from: selected.start, offset: offset) else { return }
            textView.selectedTextRange = textView.textRange(from: point, to: point)
            onChange?()
        }
    }
    func flush() {
        var count = 0
        while !pending.isEmpty {
            count += 1
            precondition(count < 100, "Host callbacks must not enqueue endless commits")
            let operation = pending.removeFirst()
            operation()
        }
    }
}

@MainActor
final class RawCommitRegressionTests: XCTestCase {
    func delayedHarness() -> (InteractionUITests.Harness, QueuedCommitProxy) {
        let h = InteractionUITests.Harness()
        let proxy = QueuedCommitProxy()
        h.controller.testingDocumentProxy = proxy
        proxy.onChange = { [weak controller = h.controller] in controller?.textDidChange(nil) }
        return (h, proxy)
    }

    func testFixtureExposesOldUnmarkOnlyFailure() {
        let proxy = QueuedCommitProxy()
        proxy.setMarkedText("かな", selectedRange: NSRange(location: 2, length: 0))
        proxy.flush()
        proxy.unmarkText() // This was the complete 2.9.2 raw-commit path.
        proxy.flush()
        XCTAssertNotNil(proxy.textView.markedTextRange, "Negative control must reproduce the missing host commit")
        AiKanaKeyboardInteraction.commit(value: "かな", markedText: "かな",
            insert: { proxy.insertText($0) }, unmark: { proxy.unmarkText() })
        proxy.flush()
        XCTAssertEqual(proxy.textView.text, "かな")
        XCTAssertNil(proxy.textView.markedTextRange)
        XCTAssertEqual(proxy.insertions, ["かな"])
    }

    func testOneTapBeforeQueuedMarksFinishCommitsRawWithoutSpace() {
        let (h, proxy) = delayedHarness()
        let button = h.control("inputSpace")
        h.flick(h.key("か")); h.flick(h.key("な"))
        XCTAssertEqual(button.title(for: .normal), "無変換")
        // Deliberately tap before any queued host updates have executed.
        h.tap(button)
        proxy.flush()
        XCTAssertEqual(proxy.textView.text, "かな")
        XCTAssertNil(proxy.textView.markedTextRange)
        XCTAssertEqual(proxy.insertions, ["かな"])
        XCTAssertEqual(proxy.unmarkCalls, 1)
        XCTAssertEqual(button.title(for: .normal), "空白")
        XCTAssertEqual(h.control("inputCommit").title(for: .normal), "改行")
        XCTAssertTrue(button === h.control("inputSpace"))
    }

    func testNextCompositionQueuedImmediatelyIsNotUnmarkedOrOverwritten() {
        let (h, proxy) = delayedHarness()
        h.flick(h.key("か")); h.flick(h.key("な"))
        h.tap(h.control("inputSpace"))
        h.flick(h.key("あ"))
        proxy.flush()
        XCTAssertEqual(proxy.textView.text, "かなあ")
        XCTAssertNotNil(proxy.textView.markedTextRange)
        XCTAssertEqual(h.control("inputSpace").title(for: .normal), "無変換")
        h.tap(h.control("inputSpace")); proxy.flush()
        XCTAssertEqual(proxy.textView.text, "かなあ")
        XCTAssertNil(proxy.textView.markedTextRange)
        XCTAssertEqual(proxy.insertions, ["かな", "あ"])
        XCTAssertEqual(proxy.unmarkCalls, 2)
    }

    func testRawCommitInsideExistingDocumentPreservesBothSidesAndCaret() {
        let (h, proxy) = delayedHarness()
        proxy.textView.text = "前\"\"後"
        proxy.textView.selectedRange = NSRange(location: 2, length: 0)
        h.flick(h.key("か")); h.flick(h.key("な"))
        proxy.flush()
        h.tap(h.control("inputSpace")); proxy.flush()
        XCTAssertEqual(proxy.textView.text, "前\"かな\"後")
        XCTAssertEqual(proxy.textView.selectedRange, NSRange(location: 4, length: 0))
        XCTAssertNil(proxy.textView.markedTextRange)
        XCTAssertEqual(proxy.insertions, ["かな"])
    }

    func testCommaAndPeriodUseTheSameExplicitCommitWithoutNewline() {
        for delta in [CGPoint.zero, CGPoint(x: -40, y: 0)] {
            let (h, proxy) = delayedHarness()
            h.flick(h.key("、。"), delta)
            let expected = delta == .zero ? "、" : "。"
            h.tap(h.control("inputCommit")); proxy.flush()
            XCTAssertEqual(proxy.textView.text, expected)
            XCTAssertNil(proxy.textView.markedTextRange)
            XCTAssertEqual(proxy.insertions, [expected])
            XCTAssertEqual(proxy.unmarkCalls, 1)
        }
    }

    func testSynchronousRealTextViewAlsoReceivesAnExplicitRawCommit() {
        let h = InteractionUITests.Harness()
        h.flick(h.key("か")); h.flick(h.key("な"))
        let marks = h.proxy.marks
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(h.proxy.inserts, 1)
        XCTAssertEqual(h.proxy.marks, marks, "Do not re-mark before committing")
        XCTAssertEqual(h.proxy.unmarks, 1)
        // A subsequent ordinary space is independent, not the missing commit.
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "かな ")
    }

    func testIdenticalUnicodeReadingIsInsertedOnceWithoutDeletingContext() {
        for raw in ["か\u{3099}", "👨‍👩‍👧‍👦", "かな、", "＠", "😊"] {
            let proxy = QueuedCommitProxy()
            proxy.textView.text = "前後"
            proxy.textView.selectedRange = NSRange(location: 1, length: 0)
            proxy.setMarkedText(raw, selectedRange: NSRange(location: (raw as NSString).length, length: 0))
            AiKanaKeyboardInteraction.commit(value: raw, markedText: raw,
                insert: { proxy.insertText($0) }, unmark: { proxy.unmarkText() })
            proxy.flush()
            XCTAssertEqual(proxy.textView.text, "前" + raw + "後")
            XCTAssertNil(proxy.textView.markedTextRange)
            XCTAssertEqual(proxy.insertions, [raw])
            XCTAssertEqual(proxy.textView.selectedRange.location, 1 + (raw as NSString).length)
        }
    }
}
'''
path.write_text(text)
print('Added seven raw-commit regressions: real UITextView, queued edits, negative control, context, Unicode and next input')
