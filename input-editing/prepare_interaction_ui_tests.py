#!/usr/bin/env python3
"""Test the generated production controller with a real UITextView document.
The real Mozc engine is tested separately; this harness stubs only its adapter.
"""
from pathlib import Path
import json

root = Path(__file__).resolve().parent.parent
out = root / '.ui-harness'
out.mkdir(exist_ok=True)
(out / 'App.swift').write_text('''import UIKit
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
''')
(out / 'NativeStub.swift').write_text('''import Foundation
final class AiKanaNativeMozc {
    static let shared = AiKanaNativeMozc()
    var isUnavailable: Bool { false }
    var displayStatus: String { "UIKit操作試験用" }
    func cachedCandidates(for reading: String) -> [String]? {
        if reading == "かな" { return ["仮名", "かな"] }
        return [reading]
    }
    func request(_ reading: String, completion: @escaping (String, [String]) -> Void) {}
}
''')
(out / 'InteractionUITests.swift').write_text(r'''import UIKit
import XCTest
@testable import AiKanaInteractionHarness

@MainActor
final class TextViewProxy: NSObject, UITextDocumentProxy {
    let textView = UITextView()
    var unmarks = 0
    var marks = 0
    var inserts = 0
    var onChange: (() -> Void)?
    var documentIdentifier = UUID()
    var documentInputMode: UITextInputMode? { textView.textInputMode }
    var hasText: Bool { textView.hasText }
    var documentContextBeforeInput: String? {
        (textView.text as NSString).substring(to: textView.selectedRange.location)
    }
    var documentContextAfterInput: String? {
        (textView.text as NSString).substring(from: NSMaxRange(textView.selectedRange))
    }
    var selectedText: String? {
        textView.selectedRange.length == 0 ? nil : (textView.text as NSString).substring(with: textView.selectedRange)
    }
    func insertText(_ text: String) { inserts += 1; textView.insertText(text); onChange?() }
    func deleteBackward() { textView.deleteBackward(); onChange?() }
    func setMarkedText(_ markedText: String, selectedRange: NSRange) {
        marks += 1
        textView.setMarkedText(markedText, selectedRange: selectedRange)
        onChange?()
    }
    func unmarkText() { unmarks += 1; textView.unmarkText(); onChange?() }
    func adjustTextPosition(byCharacterOffset offset: Int) {
        guard let selection = textView.selectedTextRange,
              let position = textView.position(from: selection.start, offset: offset) else { return }
        textView.selectedTextRange = textView.textRange(from: position, to: position)
        onChange?()
    }
}

@MainActor
final class InteractionUITests: XCTestCase {
    @MainActor final class Harness {
        let controller = KeyboardViewController()
        let proxy = TextViewProxy()
        init() {
            UserDefaults.standard.removeObject(forKey: "AiKana.conversionLearning.v1")
            UserDefaults.standard.removeObject(forKey: "AiKana.lastExplicitCandidate.v1")
            controller.testingDocumentProxy = proxy
            controller.loadViewIfNeeded()
            controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 322)
            controller.view.layoutIfNeeded()
            proxy.onChange = { [weak controller] in controller?.textDidChange(nil) }
        }
        var buttons: [AiKanaFlickButton] {
            func visit(_ view: UIView) -> [AiKanaFlickButton] {
                (view as? AiKanaFlickButton).map { [$0] } ?? view.subviews.flatMap(visit)
            }
            return visit(controller.view)
        }
        func key(_ title: String) -> AiKanaFlickButton { buttons.first { $0.title(for: .normal) == title }! }
        func control(_ id: String) -> AiKanaFlickButton { buttons.first { $0.accessibilityIdentifier == id }! }
        func flick(_ key: AiKanaFlickButton, _ delta: CGPoint = .zero) {
            key.onFlick?(.began, .zero)
            key.onFlick?(.ended, delta)
        }
        func tap(_ key: UIButton) { key.sendActions(for: .touchUpInside) }
        func frame(_ key: UIButton) -> CGRect { key.convert(key.bounds, to: controller.view) }
    }

    func testExactPlacementAndEqualEnterSize() {
        let h = Harness()
        XCTAssertEqual(h.buttons.count, 20)
        let left = h.frame(h.key("←")), ta = h.frame(h.key("た"))
        let ha = h.frame(h.key("は")), right = h.frame(h.key("→"))
        XCTAssertEqual(left.midY, ta.midY, accuracy: 0.5)
        XCTAssertEqual(right.midY, ha.midY, accuracy: 0.5)
        XCTAssertLessThan(left.maxX, ta.midX)
        XCTAssertGreaterThan(right.minX, ha.midX)
        let ra = h.frame(h.key("ら")), space = h.frame(h.control("inputSpace"))
        XCTAssertEqual(ra.midY, space.midY, accuracy: 0.5)
        XCTAssertGreaterThan(space.minX, ra.midX)
        let punctuation = h.frame(h.key("、")), enter = h.frame(h.control("inputCommit"))
        XCTAssertEqual(punctuation.midY, enter.midY, accuracy: 0.5)
        XCTAssertEqual(punctuation.width, enter.width, accuracy: 0.5)
        XCTAssertEqual(punctuation.height, enter.height, accuracy: 0.5)
        XCTAssertGreaterThan(enter.minX, punctuation.midX)
    }

    func testPunctuationCommitsWithOneTapAndNoRemarking() {
        for (delta, expected) in [(CGPoint.zero, "、"), (CGPoint(x: -40, y: 0), "。"),
                                  (CGPoint(x: 40, y: 0), "〜")] {
            let h = Harness()
            let enter = h.control("inputCommit")
            h.flick(h.key("、"), delta)
            XCTAssertEqual(h.proxy.textView.text, expected)
            XCTAssertTrue(enter === h.control("inputCommit"))
            XCTAssertEqual(enter.title(for: .normal), "確定")
            enter.setTitle("改行", for: .highlighted)
            enter.isHighlighted = true
            let marks = h.proxy.marks
            h.tap(enter)
            XCTAssertEqual(h.proxy.textView.text, expected)
            XCTAssertNil(h.proxy.textView.markedTextRange)
            XCTAssertEqual(h.proxy.unmarks, 1)
            XCTAssertEqual(h.proxy.marks, marks)
            XCTAssertEqual(enter.title(for: .normal), "改行")
        }
    }

    func testRawCommitIsOneTapWithStableKeyAndNoSpace() {
        let h = Harness()
        let space = h.control("inputSpace")
        h.flick(h.key("か")); h.flick(h.key("な"))
        XCTAssertTrue(space === h.control("inputSpace"))
        XCTAssertEqual(space.title(for: .normal), "無変換")
        space.setTitle("空白", for: .highlighted)
        space.isHighlighted = true
        h.tap(space)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(h.proxy.unmarks, 1)
        XCTAssertEqual(space.title(for: .normal), "空白")
        h.flick(h.key("あ"))
        XCTAssertEqual(h.proxy.textView.text, "かなあ")
    }

    func testConversionReplacesMarkedTextWithoutDuplication() {
        let h = Harness()
        h.flick(h.key("か")); h.flick(h.key("な"))
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "仮名")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(h.proxy.inserts, 1)
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "仮名\n")
    }

    func testSingleModeKeyCyclesAllThreeLayouts() {
        let h = Harness()
        h.tap(h.control("inputMode"))
        XCTAssertEqual(h.key("q").title(for: .normal), "q")
        h.tap(h.control("inputMode"))
        XCTAssertEqual(h.key("#").title(for: .normal), "#")
        h.tap(h.control("inputMode"))
        XCTAssertEqual(h.key("あ").title(for: .normal), "あ")
        XCTAssertEqual(h.buttons.filter { $0.accessibilityIdentifier == "inputMode" }.count, 1)
    }

    func testSymbolPagesAndEnglishPunctuation() {
        let h = Harness()
        h.tap(h.control("inputMode"))
        h.tap(h.key("a")); h.tap(h.key(",")); h.tap(h.key("."))
        XCTAssertEqual(h.proxy.textView.text, "a,.")
        h.tap(h.control("inputMode"))
        XCTAssertFalse(h.buttons.contains { $0.currentTitle == "1" })
        h.tap(h.key("#+="))
        XCTAssertEqual(h.key("€").currentTitle, "€")
        XCTAssertFalse(h.buttons.contains { $0.currentTitle == "1" })
        h.tap(h.key("記号1"))
        XCTAssertEqual(h.key("¥").currentTitle, "¥")
    }

    func testYaFlicksInsertSingleFullWidthBrackets() {
        for (offset, expected) in [(-40.0, "（"), (40.0, "）")] {
            let h = Harness()
            h.flick(h.key("や"), CGPoint(x: offset, y: 0))
            XCTAssertEqual(h.proxy.textView.text, expected)
            h.tap(h.control("inputCommit"))
            XCTAssertEqual(h.proxy.textView.text, expected)
            XCTAssertEqual(h.proxy.textView.selectedRange.location, 1)
        }
    }

    func testBracketCandidatesReplacePairAndKeepInnerCaret() {
        let h = Harness()
        h.flick(h.control("kanaModifier"), CGPoint(x: 40, y: 0))
        XCTAssertEqual(h.proxy.textView.text, "()")
        XCTAssertEqual(h.proxy.textView.selectedRange.location, 1)

        func findCandidate(in view: UIView) -> UIButton? {
            if let button = view as? UIButton, button.currentTitle == "【】" { return button }
            return view.subviews.lazy.compactMap { findCandidate(in: $0) }.first
        }
        guard let candidate = findCandidate(in: h.controller.view) else {
            return XCTFail("Bracket candidate is missing")
        }
        h.tap(candidate)
        XCTAssertEqual(h.proxy.textView.text, "【】")
        XCTAssertEqual(h.proxy.textView.selectedRange.location, 1)
        XCTAssertNil(h.proxy.textView.markedTextRange)
        h.flick(h.key("あ")); h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "【あ】")
    }

    func testRawCommitResetsKanaModifierUntilNextInput() {
        for kana in ["あ", "か", "は"] {
            let h = Harness()
            let modifier = h.control("kanaModifier")
            h.flick(h.key(kana))
            XCTAssertNotEqual(modifier.currentTitle, "@")
            h.tap(h.control("inputSpace"))
            XCTAssertEqual(modifier.currentTitle, "@")
            XCTAssertEqual(h.proxy.textView.text, kana)
            h.flick(h.key(kana))
            XCTAssertNotEqual(modifier.currentTitle, "@")
        }
    }

    func testPairedQuotesKeepInnerCaretAndCommitWithoutNewline() {
        let h = Harness()
        h.flick(h.control("kanaModifier"), CGPoint(x: 0, y: -40))
        XCTAssertEqual(h.proxy.textView.text, "\"\"")
        XCTAssertEqual(h.proxy.textView.selectedRange.location, 1)
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "\"\"")
        h.flick(h.key("あ")); h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "\"あ\"")
        XCTAssertEqual(h.proxy.textView.selectedRange.location, 2)
    }
}
''')
settings = {
    'SWIFT_VERSION': '5.0', 'IPHONEOS_DEPLOYMENT_TARGET': '16.0',
    'CODE_SIGNING_ALLOWED': 'NO', 'GENERATE_INFOPLIST_FILE': 'YES',
    'SWIFT_ACTIVE_COMPILATION_CONDITIONS': '$(inherited) AIKANA_UI_TESTS',
}
sources = [{'path': str(p.relative_to(root))} for p in (root/'KeyboardExtension').glob('*.swift')]
sources += [{'path': '.ui-harness/App.swift'}, {'path': '.ui-harness/NativeStub.swift'}]
sources += [{'path': f'input-editing/{name}.swift'} for name in ['AiKanaInputBehavior', 'AiKanaTypeAhead', 'AiKanaKeyboardInteraction']]
for resource in (root/'RelatedDictionaries').glob('*.sqlite'):
    sources.append({'path': str(resource.relative_to(root)), 'buildPhase': 'resources'})
project = {
    'name': 'AiKanaInteractionHarness', 'settings': {'base': settings},
    'targets': {
        'AiKanaInteractionHarness': {
            'type': 'application', 'platform': 'iOS', 'sources': sources,
            'settings': {'base': {'PRODUCT_BUNDLE_IDENTIFIER': 'jp.aikana.interaction.harness',
                                  'INFOPLIST_KEY_UILaunchScreen_Generation': 'YES'}}
        },
        'AiKanaInteractionTests': {
            'type': 'bundle.unit-test', 'platform': 'iOS',
            'sources': [{'path': '.ui-harness/InteractionUITests.swift'}],
            'dependencies': [{'target': 'AiKanaInteractionHarness'}],
            'settings': {'base': {'PRODUCT_BUNDLE_IDENTIFIER': 'jp.aikana.interaction.tests',
                'TEST_HOST': '$(BUILT_PRODUCTS_DIR)/AiKanaInteractionHarness.app/AiKanaInteractionHarness',
                'BUNDLE_LOADER': '$(TEST_HOST)'}}
        }
    },
    'schemes': {'AiKanaInteractionHarness': {
        'build': {'targets': {'AiKanaInteractionHarness': 'all', 'AiKanaInteractionTests': ['test']}},
        'test': {'targets': ['AiKanaInteractionTests']}
    }}
}
(root / 'project-interaction-tests.json').write_text(json.dumps(project, indent=2))
print('UIKit test harness uses the generated production controller and real UITextView marked text.')

