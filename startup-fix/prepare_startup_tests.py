#!/usr/bin/env python3
"""Add lifecycle tests to the generated UIKit harness; no network or text is sent."""
from pathlib import Path
import json

root = Path(__file__).resolve().parent.parent
out = root / '.ui-harness'
assert out.is_dir(), 'Generate the normal UIKit harness first'
(out / 'StartupRegressionTests.swift').write_text(r'''import UIKit
import XCTest
@testable import AiKanaInteractionHarness

@MainActor
final class StartupDocumentProxy: NSObject, UITextDocumentProxy {
    var identityReads = 0
    var edits = 0
    var documentIdentifier: UUID { identityReads += 1; return UUID() }
    var documentInputMode: UITextInputMode? { nil }
    var documentContextBeforeInput: String? { nil }
    var documentContextAfterInput: String? { nil }
    var selectedText: String? { nil }
    var hasText: Bool { false }
    func insertText(_ text: String) { edits += 1 }
    func deleteBackward() { edits += 1 }
    func setMarkedText(_ text: String, selectedRange: NSRange) { edits += 1 }
    func unmarkText() { edits += 1 }
    func adjustTextPosition(byCharacterOffset offset: Int) { edits += 1 }
}

@MainActor
final class StartupRegressionTests: XCTestCase {
    func buttons(_ view: UIView) -> [UIButton] {
        var result = view.subviews.flatMap(buttons)
        if let button = view as? UIButton { result.append(button) }
        return result
    }
    func testColdStartDoesNotReadHostDocumentIdentifier() {
        let proxy = StartupDocumentProxy()
        let controller = KeyboardViewController()
        controller.testingDocumentProxy = proxy
        controller.testingGoogleFullAccess = false
        var sends = 0
        controller.testingGoogleFetch = { _, _ in sends += 1 }
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 322)
        controller.view.layoutIfNeeded()
        XCTAssertEqual(proxy.identityReads, 0, "Cold boot must not bridge an unavailable host UUID")
        XCTAssertEqual(proxy.edits, 0)
        XCTAssertEqual(sends, 0)
        XCTAssertEqual(buttons(controller.view).compactMap { $0 as? AiKanaFlickButton }.count, 20)
        let lookup = buttons(controller.view).first { $0.accessibilityIdentifier == "googleCandidateLookup" }
        XCTAssertNotNil(lookup)
        XCTAssertFalse(lookup?.isEnabled ?? true)
    }
    func testCallbacksBeforeViewLoadDoNotReadDocumentOrForceLoad() {
        let proxy = StartupDocumentProxy()
        let controller = KeyboardViewController()
        controller.testingDocumentProxy = proxy
        controller.textDidChange(nil)
        controller.selectionDidChange(nil)
        XCTAssertFalse(controller.isViewLoaded)
        XCTAssertEqual(proxy.identityReads, 0)
        XCTAssertEqual(proxy.edits, 0)
    }
    func testColdStartWithRealUnattachedUIKitProxy() {
        // Crucial difference from all previous tests: no testingDocumentProxy.
        // The real UIKit proxy has not been attached to a host UITextView.
        let controller = KeyboardViewController()
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 322)
        controller.view.layoutIfNeeded()
        controller.textDidChange(nil)
        controller.selectionDidChange(nil)
        XCTAssertEqual(buttons(controller.view).compactMap { $0 as? AiKanaFlickButton }.count, 20)
        XCTAssertNotNil(buttons(controller.view).first { $0.accessibilityIdentifier == "inputSpace" })
    }
    func testRepeatedUnattachedLifecycleAndNoConsentStillWorks() {
        UserDefaults.standard.removeObject(forKey: AiKanaGoogleCandidates.consentKey)
        for _ in 0..<5 {
            autoreleasepool {
                let controller = KeyboardViewController()
                controller.loadViewIfNeeded()
                controller.beginAppearanceTransition(true, animated: false)
                controller.endAppearanceTransition()
                controller.textDidChange(nil)
                controller.selectionDidChange(nil)
                controller.beginAppearanceTransition(false, animated: false)
                controller.endAppearanceTransition()
                XCTAssertEqual(buttons(controller.view).compactMap { $0 as? AiKanaFlickButton }.count, 20)
            }
        }
    }
}
''')
path = root / 'project-interaction-tests.json'
project = json.loads(path.read_text())
project['targets']['AiKanaInteractionTests']['sources'].append({'path': '.ui-harness/StartupRegressionTests.swift'})
path.write_text(json.dumps(project, indent=2))
print('STARTUP_TESTS_PREPARED: real unattached UIKit proxy, pre-load callbacks, repeated lifecycle and no network')
