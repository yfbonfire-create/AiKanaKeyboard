#!/usr/bin/env python3
from pathlib import Path
import json

root = Path(__file__).resolve().parent.parent
out = root/'.ui-harness'
(out/'GoogleCandidateUITests.swift').write_text(r'''import UIKit
import XCTest
@testable import AiKanaInteractionHarness

@MainActor
final class GoogleCandidateUITests: XCTestCase {
    typealias Harness = InteractionUITests.Harness

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: AiKanaGoogleCandidates.consentKey)
        super.tearDown()
    }
    func allButtons(_ view: UIView) -> [UIButton] {
        var values = view.subviews.flatMap(allButtons)
        if let button = view as? UIButton { values.append(button) }
        return values
    }
    func lookup(_ h: Harness) -> UIButton {
        allButtons(h.controller.view).first { $0.accessibilityIdentifier == "googleCandidateLookup" }!
    }
    func network(_ h: Harness) -> [UIButton] {
        allButtons(h.controller.view).filter { $0.accessibilityIdentifier?.hasPrefix("googleCandidate:") == true }
    }
    func permit(_ h: Harness) {
        UserDefaults.standard.set(true, forKey: AiKanaGoogleCandidates.consentKey)
        h.controller.testingGoogleFullAccess = true
    }
    func kana(_ h: Harness) { h.flick(h.key("か")); h.flick(h.key("な")) }

    func testTypingAndConfirmNeverAutomaticallySendGoogle() {
        let h = Harness(); permit(h)
        var requests = 0
        h.controller.testingGoogleFetch = { _, _ in requests += 1 }
        kana(h)
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(requests, 0)
        XCTAssertFalse(lookup(h).isEnabled)
    }
    func testExplicitButtonAddsWithoutCommittingAndSelectionInsertsOnlyValue() {
        let h = Harness(); permit(h)
        var sent: [String] = []
        var finish: ((Result<[String], Error>) -> Void)?
        h.controller.testingGoogleFetch = { reading, callback in sent.append(reading); finish = callback }
        kana(h)
        let marks = h.proxy.marks
        h.tap(lookup(h))
        XCTAssertEqual(sent, ["かな"])
        XCTAssertFalse(lookup(h).isEnabled)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertEqual(h.proxy.inserts, 0)
        finish?(.success(["仮名", "佳名", "通信経路検証専用語", "通信経路検証専用語", "かな"]))
        XCTAssertEqual(network(h).count, 1)
        XCTAssertEqual(h.proxy.marks, marks)
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        guard let candidate = network(h).first else {
            XCTFail("The local name and other duplicates must be filtered without dropping the new candidate")
            return
        }
        XCTAssertEqual(candidate.accessibilityIdentifier, "googleCandidate:通信経路検証専用語")
        h.tap(candidate)
        XCTAssertEqual(h.proxy.textView.text, "通信経路検証専用語")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(h.control("inputSpace").title(for: .normal), "空白")
        XCTAssertFalse(h.proxy.textView.text.contains("ネット"))
        let learned = UserDefaults.standard.dictionary(forKey: "AiKana.conversionLearning.v1") as? [String: [String: Int]]
        XCTAssertNil(learned?["かな"]?["通信経路検証専用語"])
    }
    func testNetworkAdditionsDoNotChangeDefaultConfirm() {
        let h = Harness(); permit(h)
        h.controller.testingGoogleFetch = { _, finish in finish(.success(["通信経路検証専用語"])) }
        kana(h); h.tap(lookup(h))
        XCTAssertEqual(network(h).count, 1)
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "仮名")
    }
    func testOldResultCannotReturnAfterReadingChangesAndReturnsToSameText() {
        let h = Harness(); permit(h)
        var finish: ((Result<[String], Error>) -> Void)?
        h.controller.testingGoogleFetch = { _, callback in finish = callback }
        kana(h); h.tap(lookup(h))
        h.flick(h.key("あ")); h.tap(h.key("⌫"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        finish?(.success(["通信経路検証専用語"]))
        XCTAssertTrue(network(h).isEmpty)
        XCTAssertEqual(h.proxy.textView.text, "かな")
    }
    func testFullAccessAndConsentAreBothRequired() {
        let h = Harness()
        var requests = 0
        h.controller.testingGoogleFetch = { _, _ in requests += 1 }
        UserDefaults.standard.set(true, forKey: AiKanaGoogleCandidates.consentKey)
        h.controller.testingGoogleFullAccess = false
        kana(h); h.tap(lookup(h))
        XCTAssertEqual(requests, 0)
        UserDefaults.standard.removeObject(forKey: AiKanaGoogleCandidates.consentKey)
        h.controller.testingGoogleFullAccess = true
        h.tap(lookup(h))
        XCTAssertEqual(requests, 0)
    }
    func testFailureLeavesReadingAndLocalCandidatesUntouched() {
        let h = Harness(); permit(h)
        h.controller.testingGoogleFetch = { _, finish in finish(.failure(AiKanaGoogleCandidates.Failure.transport)) }
        kana(h); h.tap(lookup(h))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertTrue(network(h).isEmpty)
        XCTAssertTrue(lookup(h).isEnabled)
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
    func testLiteralPunctuationDoesNotRequestGoogle() {
        let h = Harness(); permit(h)
        var requests = 0
        h.controller.testingGoogleFetch = { _, _ in requests += 1 }
        h.flick(h.key("、。")); h.tap(lookup(h))
        XCTAssertEqual(requests, 0)
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "、")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
    func testDifferentDocumentRejectsPendingResult() {
        let h = Harness(); permit(h)
        var finish: ((Result<[String], Error>) -> Void)?
        h.controller.testingGoogleFetch = { _, callback in finish = callback }
        kana(h); h.tap(lookup(h))
        h.proxy.documentIdentifier = UUID()
        h.controller.textDidChange(nil)
        finish?(.success(["通信経路検証専用語"]))
        XCTAssertTrue(network(h).isEmpty)
    }
    func testAndroidSpellingAppearsWithoutNetworkAndKeepsCompactKeys() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = false
        var requests = 0
        h.controller.testingGoogleFetch = { _, _ in requests += 1 }
        h.flick(h.key("あ"))
        h.flick(h.key("わ"), CGPoint(x: 0, y: -40))
        h.flick(h.key("た"), CGPoint(x: 0, y: 40))
        h.flick(h.control("kanaModifier"), CGPoint(x: -40, y: 0))
        h.flick(h.key("ら"), CGPoint(x: 0, y: 40))
        h.flick(h.key("あ"), CGPoint(x: -40, y: 0))
        h.flick(h.key("た"), CGPoint(x: 0, y: 40))
        h.flick(h.control("kanaModifier"), CGPoint(x: -40, y: 0))
        XCTAssertEqual(h.proxy.textView.text, "あんどろいど")
        XCTAssertEqual(requests, 0)
        XCTAssertEqual(h.buttons.count, 20)
        let candidate = allButtons(h.controller.view).first { $0.title(for: .normal) == "Android" }
        XCTAssertNotNil(candidate)
        if let candidate { h.tap(candidate) }
        XCTAssertEqual(h.proxy.textView.text, "Android")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
}
''')
path = root/'project-interaction-tests.json'
project = json.loads(path.read_text())
project['targets']['AiKanaInteractionTests']['sources'].append({'path': '.ui-harness/GoogleCandidateUITests.swift'})
path.write_text(json.dumps(project, indent=2))
print('Manual Google UIKit tests use an injected transport; no user text or test fixtures are sent online.')
