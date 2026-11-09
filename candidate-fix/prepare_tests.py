#!/usr/bin/env python3
from pathlib import Path
import json

root = Path(__file__).resolve().parent.parent
out = root/'.ui-harness'
base = out/'InteractionUITests.swift'
s = base.read_text()
old = '    var documentIdentifier = UUID()'
# The raw-commit tests append a second, queued proxy. Instrument TextViewProxy
# only; both original tests and their fault-injection fixture stay intact.
assert s.count(old) == 2
s = s.replace(old, '''    var rawDocumentIdentifier = UUID()
    var documentReads = 0
    var documentIdentifier: UUID {
        get { documentReads += 1; return rawDocumentIdentifier }
        set { rawDocumentIdentifier = newValue }
    }''', 1)
base.write_text(s)
(out/'CandidateFixUITests.swift').write_text(r'''import UIKit
import XCTest
@testable import AiKanaInteractionHarness

@MainActor
final class CandidateFixUITests: XCTestCase {
    typealias Harness = InteractionUITests.Harness
    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: AiKanaGoogleCandidates.consentKey)
    }
    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: AiKanaGoogleCandidates.consentKey)
        super.tearDown()
    }
    func buttons(_ view: UIView) -> [UIButton] {
        var result = view.subviews.flatMap(buttons)
        if let b = view as? UIButton { result.append(b) }
        return result
    }
    func button(_ h: Harness, _ id: String) -> UIButton? {
        buttons(h.controller.view).first { $0.accessibilityIdentifier == id }
    }
    func lookup(_ h: Harness) { h.tap(button(h, "googleCandidateLookup")!) }
    func kana(_ h: Harness) { h.flick(h.key("か")); h.flick(h.key("な")) }
    func enterEnglish(_ h: Harness, _ word: String) {
        h.tap(h.control("inputMode"))
        for letter in word { h.tap(h.key(String(letter))) }
    }
    func choose(_ h: Harness, _ word: String, file: StaticString = #filePath, line: UInt = #line) {
        let value = buttons(h.controller.view).first { $0.title(for: .normal) == word }
        XCTAssertNotNil(value, "Missing candidate: \(word)", file: file, line: line)
        if let value { h.tap(value) }
    }

    func testFirstUseShowsInlineConsentWithoutModalOrRemoteIdentityRead() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        var requests = 0
        h.controller.testingGoogleFetch = { _, _ in requests += 1 }
        kana(h); lookup(h)
        XCTAssertNotNil(button(h, "googlePanelAccept"))
        XCTAssertNil(h.controller.presentedViewController)
        XCTAssertEqual(h.proxy.documentReads, 0)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(requests, 0)
        let panel = button(h, "googlePanelAccept")!.superview!.superview!.superview!
        h.controller.view.layoutIfNeeded()
        XCTAssertLessThanOrEqual(panel.frame.height, h.controller.view.bounds.height + 1)
        h.tap(button(h, "googlePanelCancel")!)
        XCTAssertNil(button(h, "googlePanelAccept"))
        XCTAssertFalse(UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
    func testConsentSendsOnceThenCandidateTapCommitsOnlyChosenText() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        var readings: [String] = []
        h.controller.testingGoogleFetch = { reading, done in
            readings.append(reading); done(.success(["通信経路検証専用語"]))
        }
        kana(h); lookup(h)
        h.tap(button(h, "googlePanelAccept")!)
        XCTAssertEqual(readings, ["かな"])
        XCTAssertEqual(h.proxy.documentReads, 0)
        XCTAssertNil(h.controller.presentedViewController)
        XCTAssertNil(button(h, "googlePanelAccept"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        let candidate = button(h, "googleCandidate:通信経路検証専用語")
        XCTAssertNotNil(candidate)
        if let candidate { h.tap(candidate) }
        XCTAssertEqual(h.proxy.textView.text, "通信経路検証専用語")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
    func testFirstUseCancelledOnHostChangeCannotSendOldReading() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        var calls = 0
        h.controller.testingGoogleFetch = { _, _ in calls += 1 }
        kana(h); lookup(h)
        let oldAccept = button(h, "googlePanelAccept")!
        h.controller.selectionDidChange(nil)
        XCTAssertNil(button(h, "googlePanelAccept"))
        h.tap(oldAccept)
        XCTAssertEqual(calls, 0)
        XCTAssertFalse(UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey))
    }
    func testFullAccessRevokedWhileConsentVisibleDoesNotSend() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        var calls = 0
        h.controller.testingGoogleFetch = { _, _ in calls += 1 }
        kana(h); lookup(h)
        h.controller.testingGoogleFullAccess = false
        h.tap(button(h, "googlePanelAccept")!)
        XCTAssertEqual(calls, 0)
        XCTAssertFalse(UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey))
        XCTAssertEqual(h.proxy.textView.text, "かな")
    }
    func testInlineRevokeAndAlreadyConsentedLookupNeverPresentController() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        UserDefaults.standard.set(true, forKey: AiKanaGoogleCandidates.consentKey)
        h.controller.testingGoogleFetch = { _, done in done(.success(["通信経路検証専用語"])) }
        kana(h); lookup(h)
        XCTAssertNotNil(button(h, "googleCandidate:通信経路検証専用語"))
        h.flick(h.key("⚙"))
        h.tap(h.key("ネット候補"))
        XCTAssertNil(h.controller.presentedViewController)
        h.tap(button(h, "googlePanelRevoke")!)
        XCTAssertFalse(UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey))
        XCTAssertNil(button(h, "googleCandidate:通信経路検証専用語"))
    }
    func testRepeatCancelAndKeyboardHideDoNotLoseComposition() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = true
        var calls = 0
        h.controller.testingGoogleFetch = { _, _ in calls += 1 }
        kana(h)
        for _ in 0..<10 {
            lookup(h)
            XCTAssertNotNil(button(h, "googlePanelAccept"))
            h.tap(button(h, "googlePanelCancel")!)
        }
        lookup(h)
        h.controller.viewWillDisappear(false)
        XCTAssertNil(button(h, "googlePanelAccept"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertEqual(calls, 0)
        XCTAssertEqual(h.proxy.documentReads, 0)
    }
    func testEnglishPrefixStaysMarkedAndAndroidCanBeSelectedOffline() {
        let h = Harness()
        h.controller.testingGoogleFullAccess = false
        var calls = 0
        h.controller.testingGoogleFetch = { _, _ in calls += 1 }
        enterEnglish(h, "and")
        XCTAssertEqual(h.proxy.textView.text, "and")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        choose(h, "Android")
        XCTAssertEqual(h.proxy.textView.text, "Android")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(calls, 0)
    }
    func testEnglishHelloSelectionAndRawCommit() {
        let h = Harness()
        enterEnglish(h, "hel")
        choose(h, "hello")
        XCTAssertEqual(h.proxy.textView.text, "hello")
        h.tap(h.control("inputSpace"))
        for letter in "hel" { h.tap(h.key(String(letter))) }
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.proxy.textView.text, "hello hel")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertEqual(h.control("inputSpace").title(for: .normal), "空白")
    }
    func testPreviouslySelectedCompletionDoesNotAutofillOnConfirm() {
        let h = Harness()
        enterEnglish(h, "hel"); choose(h, "hello")
        h.tap(h.control("inputSpace"))
        for letter in "hel" { h.tap(h.key(String(letter))) }
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "hello hel")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }
    func testEnglishBackspaceAndModeSwitchKeepText() {
        let h = Harness()
        enterEnglish(h, "hell")
        h.tap(h.key("⌫"))
        XCTAssertEqual(h.proxy.textView.text, "hel")
        h.tap(h.control("inputMode"))
        XCTAssertEqual(h.proxy.textView.text, "hel")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertNotNil(h.key("#"))
    }
    func testKanaPrefixAddsAndroidBeforeWholeReadingIsTyped() {
        let h = Harness()
        h.flick(h.key("あ"))
        h.flick(h.key("わ"), CGPoint(x: 0, y: -40))
        h.flick(h.key("た"), CGPoint(x: 0, y: 40))
        h.flick(h.control("kanaModifier"), CGPoint(x: -40, y: 0))
        XCTAssertEqual(h.proxy.textView.text, "あんど")
        choose(h, "Android")
        XCTAssertEqual(h.proxy.textView.text, "Android")
        XCTAssertEqual(h.buttons.count, 20)
    }
    func testCollapseShowsOnlyReopenAndKeepsComposition() {
        let h = Harness()
        kana(h)
        h.tap(button(h, "keyboardCollapse")!)
        let reopen = button(h, "keyboardReopen")!
        XCTAssertFalse(reopen.isHidden)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        let heights = h.controller.view.constraints.filter { $0.firstAttribute == .height && $0.secondItem == nil }
        XCTAssertTrue(heights.contains { $0.constant == 40 })
        h.tap(reopen)
        XCTAssertTrue(reopen.isHidden)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertEqual(h.buttons.count, 20)
        XCTAssertTrue(heights.contains { $0.constant > 200 })
    }

    func testRelatedGroupsOpenOneRowAndCloseWhenReadingChanges() {
        let shelf = AiKanaCandidateShelf()
        shelf.setRelatedContext(reading: "たのしい", paraphrases: ["気分が弾む"])
        shelf.update(normal: ["楽しい"], synonyms: ["愉快"], selected: "楽しい")
        let row = shelf.subviews.flatMap(\.subviews).first { $0.accessibilityIdentifier == "relatedCandidateRow" }!
        let choices = buttons(shelf)
        let synonyms = choices.first { $0.title(for: .normal) == "類語" }!
        let paraphrases = choices.first { $0.title(for: .normal) == "言換" }!
        XCTAssertTrue(row.isHidden)
        XCTAssertFalse(synonyms.isHidden)
        XCTAssertFalse(paraphrases.isHidden)
        synonyms.sendActions(for: .touchUpInside)
        XCTAssertFalse(row.isHidden)
        XCTAssertEqual(buttons(row).map { $0.title(for: .normal) }, ["愉快"])
        paraphrases.sendActions(for: .touchUpInside)
        XCTAssertEqual(buttons(row).map { $0.title(for: .normal) }, ["気分が弾む"])
        shelf.setRelatedContext(reading: "かな", paraphrases: [])
        shelf.update(normal: ["仮名"], synonyms: [], selected: "仮名")
        XCTAssertTrue(row.isHidden)
        XCTAssertTrue(synonyms.isHidden)
        XCTAssertTrue(paraphrases.isHidden)
    }

    func testPackagedDictionariesAndExactProperNameReadings() {
        let synonyms = AiKanaRelatedDictionary.synonyms(sources: ["自動車"], excluding: [], limit: 30)
        XCTAssertTrue(synonyms.contains("オートモービル"))
        let rewrites = AiKanaRelatedDictionary.paraphrases(sources: ["選定"], excluding: [], limit: 30)
        XCTAssertTrue(rewrites.contains("選択"))
        for (reading, spelling) in [("フジサン", "富士山"), ("しなのがわ", "信濃川"),
                                    ("びわこ", "琵琶湖"), ("はなこ", "花子")] {
            XCTAssertTrue(AiKanaRelatedDictionary.properNames(for: reading).contains(spelling))
        }
        XCTAssertTrue(AiKanaRelatedDictionary.corrections(for: "びわこ", excluding: []).isEmpty)
    }

    func testTypingCorrectionIsOfferedAndOnlyAppliedWhenTapped() {
        let h = Harness()
        h.flick(h.key("は"), CGPoint(x: 0, y: -40))
        h.flick(h.key("あ"), CGPoint(x: -40, y: 0))
        h.flick(h.key("わ"), CGPoint(x: 0, y: -40))
        h.flick(h.key("か"), CGPoint(x: -40, y: 0))
        XCTAssertEqual(h.proxy.textView.text, "ふいんき")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        let toggle = buttons(h.controller.view).first { $0.title(for: .normal) == "訂正" }
        guard let toggle else { XCTFail("Missing correction tab"); return }
        XCTAssertFalse(toggle.isHidden)
        h.tap(toggle)
        XCTAssertEqual(h.proxy.textView.text, "ふいんき")
        let row = toggle.superview?.superview?.subviews.first { $0.accessibilityIdentifier == "relatedCandidateRow" }
        let correction = row.flatMap { buttons($0).first { $0.title(for: .normal) == "雰囲気" } }
        guard let correction else { XCTFail("Missing correction candidate"); return }
        h.tap(correction)
        XCTAssertEqual(h.proxy.textView.text, "雰囲気")
        XCTAssertNil(h.proxy.textView.markedTextRange)
    }

    func testEnglishSpellingCorrectionIsOptionalAndPreservesCase() {
        let h = Harness()
        enterEnglish(h, "teh")
        XCTAssertEqual(h.proxy.textView.text, "teh")
        guard let toggle = buttons(h.controller.view).first(where: { $0.title(for: .normal) == "訂正" })
        else { XCTFail("Missing English correction tab"); return }
        XCTAssertFalse(toggle.isHidden)
        h.tap(toggle)
        XCTAssertEqual(h.proxy.textView.text, "teh")
        let row = toggle.superview?.superview?.subviews.first { $0.accessibilityIdentifier == "relatedCandidateRow" }
        guard let correction = row.flatMap({ buttons($0).first { $0.title(for: .normal) == "the" } })
        else { XCTFail("Missing spelling suggestion"); return }
        h.tap(correction)
        XCTAssertEqual(h.proxy.textView.text, "the")
        XCTAssertNil(h.proxy.textView.markedTextRange)

        let raw = Harness()
        enterEnglish(raw, "teh")
        raw.tap(raw.control("inputCommit"))
        XCTAssertEqual(raw.proxy.textView.text, "teh")
        XCTAssertEqual(AiKanaWordPrediction.spellingSuggestions(reading: "RECIEVE", system: ["receive"]), ["RECEIVE"])
        XCTAssertEqual(AiKanaWordPrediction.spellingSuggestions(reading: "Helo", system: ["hello"]), ["Hello"])
        XCTAssertTrue(AiKanaWordPrediction.spellingSuggestions(reading: "hello", system: ["help"]).isEmpty)
    }

    func testEnglishCaseDeduplicationAndBounds() {
        let lower = AiKanaWordPrediction.suggestions(reading: "hel", system: ["hello", "help", "x"], learned: [:])
        XCTAssertEqual(lower.first, "hel")
        XCTAssertTrue(lower.contains("hello")); XCTAssertTrue(lower.contains("help"))
        XCTAssertEqual(Set(lower).count, lower.count)
        XCTAssertFalse(lower.contains("x"))
        let upper = AiKanaWordPrediction.suggestions(reading: "HEL", system: ["hello"], learned: [:])
        XCTAssertTrue(upper.contains("HELLO"))
        let title = AiKanaWordPrediction.suggestions(reading: "Hel", system: ["hello"], learned: [:])
        XCTAssertTrue(title.contains("Hello"))
        XCTAssertEqual(AiKanaWordPrediction.suggestions(reading: "h", system: ["hello"], learned: [:]), ["h"])
        XCTAssertTrue(AiKanaLatinCandidates.prefixCandidates(for: "アンド").contains("Android"))
        XCTAssertTrue(AiKanaLatinCandidates.prefixCandidates(for: "あ").isEmpty)
    }
    func testSystemEnglishDictionaryRequestCompletesWithoutNetwork() async {
        let engine = AiKanaWordPrediction()
        let done = expectation(description: "Local English dictionary completes")
        engine.request("hel") { reading in
            XCTAssertEqual(reading, "hel")
            XCTAssertTrue(Thread.isMainThread)
            let words = AiKanaWordPrediction.suggestions(reading: reading, system: engine.cached(reading), learned: [:])
            XCTAssertTrue(words.contains("hello"))
            done.fulfill()
        }
        await fulfillment(of: [done], timeout: 10)
        engine.cancel()
    }
}
''')
path = root/'project-interaction-tests.json'
project = json.loads(path.read_text())
project['targets']['AiKanaInteractionTests']['sources'].append({'path': '.ui-harness/CandidateFixUITests.swift'})
path.write_text(json.dumps(project, indent=2))
print('CANDIDATE_FIX_TESTS_PREPARED: first-use consent, no UUID reads, manual-only network, English and kana prefix completion')
