#!/usr/bin/env python3
from pathlib import Path
import json

root = Path(__file__).resolve().parent.parent
out = root/'.ui-harness'
(out/'CandidateFixUITests.swift').write_text(r'''import UIKit
import XCTest
@testable import AiKanaInteractionHarness

@MainActor
final class CandidateFixUITests: XCTestCase {
    typealias Harness = InteractionUITests.Harness
    func buttons(_ view: UIView) -> [UIButton] {
        var result = view.subviews.flatMap(buttons)
        if let b = view as? UIButton { result.append(b) }
        return result
    }
    func button(_ h: Harness, _ id: String) -> UIButton? {
        buttons(h.controller.view).first { $0.accessibilityIdentifier == id }
    }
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

    func testEnglishPrefixStaysMarkedAndAndroidCanBeSelectedOffline() {
        let h = Harness()
        enterEnglish(h, "and")
        XCTAssertEqual(h.proxy.textView.text, "and")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)
        choose(h, "Android")
        XCTAssertEqual(h.proxy.textView.text, "Android")
        XCTAssertNil(h.proxy.textView.markedTextRange)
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
    func testPaymentBrandSpellingsCanBeSelectedFromKana() {
        let quic = Harness()
        quic.flick(quic.key("か"), CGPoint(x: 0, y: -40))
        quic.flick(quic.key("あ"), CGPoint(x: -40, y: 0))
        quic.flick(quic.key("た"), CGPoint(x: 0, y: -40))
        quic.flick(quic.control("kanaModifier"))
        quic.flick(quic.key("か"), CGPoint(x: 0, y: -40))
        quic.flick(quic.key("は"), CGPoint(x: 40, y: 0))
        quic.flick(quic.control("kanaModifier"), CGPoint(x: 40, y: 0))
        quic.flick(quic.key("あ"), CGPoint(x: -40, y: 0))
        XCTAssertEqual(quic.proxy.textView.text, "くいっくぺい")
        choose(quic, "QUICPay")
        XCTAssertEqual(quic.proxy.textView.text, "QUICPay")

        let pay = Harness()
        for _ in 0..<2 {
            pay.flick(pay.key("は"), CGPoint(x: 40, y: 0))
            pay.flick(pay.control("kanaModifier"), CGPoint(x: 40, y: 0))
            pay.flick(pay.key("あ"), CGPoint(x: -40, y: 0))
        }
        XCTAssertEqual(pay.proxy.textView.text, "ぺいぺい")
        choose(pay, "PayPay")
        XCTAssertEqual(pay.proxy.textView.text, "PayPay")
    }

    func testSelectedWordMovesToFrontAndPersists() {
        let h = Harness()
        kana(h)
        choose(h, "カナ")
        kana(h)
        h.tap(h.control("inputCommit"))
        XCTAssertEqual(h.proxy.textView.text, "カナカナ")
        let learned = UserDefaults.standard.dictionary(forKey: "AiKana.conversionLearning.v1")
        let counts = learned?["かな"] as? [String: Int]
        XCTAssertEqual(counts?["カナ"], 1)
    }

    func testLearnedChoicesSurviveMissingDictionaryEntry() {
        let ranked = AiKanaCandidateRanking.rank(reading: "かな",
            candidates: ["仮名", "かな", "仮名"],
            learned: ["かな": ["佳奈": 3, "カナ": 5]])
        XCTAssertEqual(Array(ranked.prefix(2)), ["カナ", "佳奈"])
        XCTAssertEqual(Set(ranked).count, ranked.count)
        let english = AiKanaCandidateRanking.rank(reading: "hel",
            candidates: ["hel", "hello"], learned: ["hel": ["hello": 10]], preserveLiteral: true)
        XCTAssertEqual(english.first, "hel")
    }

    func testExplicitCorrectionOverridesLegacyAutomaticCount() {
        let values = AiKanaCandidateRanking.rank(reading: "はし", candidates: ["派し", "橋"],
            learned: ["はし": ["派し": 100, "橋": 1]], recent: ["はし": "橋"])
        XCTAssertEqual(values.first, "橋")
        let migrated = AiKanaCandidateRanking.rank(reading: "はし", candidates: ["橋", "箸"],
            learned: ["はし": ["派し": 100]], recent: [:])
        XCTAssertEqual(migrated.first, "橋")
        XCTAssertTrue(migrated.contains("派し"))
    }
    func testContextRankingProtectsNativeTopAndCannotPromoteLongTail() {
        let base = ["橋", "箸", "端", "はし", "ハシ", "土師", "櫨", "嘴", "レアな補完"]
        let ranked = AiKanaCandidateRanking.contextual(base: base, ranked: ["レアな補完", "箸", "不正な候補", "箸"])
        XCTAssertEqual(ranked.first, "橋")
        XCTAssertEqual(ranked[1], "箸")
        XCTAssertEqual(ranked.last, "レアな補完")
        XCTAssertEqual(Set(ranked), Set(base))
    }
    func testUAcceptsDakutenAndRawCommitResetsModifier() {
        let h = Harness()
        h.flick(h.key("あ"), CGPoint(x: 0, y: -40))
        XCTAssertEqual(h.proxy.textView.text, "う")
        h.flick(h.control("kanaModifier"), CGPoint(x: -40, y: 0))
        XCTAssertEqual(h.proxy.textView.text, "ゔ")
        h.tap(h.control("inputSpace"))
        XCTAssertEqual(h.control("kanaModifier").currentTitle, "@")
    }
    func testYaSingleBracketsOfferMatchingSideAndReplaceWithoutPairing() {
        for (delta, input, expected) in [(CGPoint(x: -40, y: 0), "（", "【"),
                                        (CGPoint(x: 40, y: 0), "）", "】")] {
            let h = Harness()
            h.flick(h.key("や"), delta)
            XCTAssertEqual(h.proxy.textView.text, input)
            choose(h, expected)
            XCTAssertEqual(h.proxy.textView.text, expected)
            XCTAssertNil(h.proxy.textView.markedTextRange)
            XCTAssertEqual(h.proxy.textView.selectedRange.location, 1)
        }
    }
    func testFullNameDictionaryIncludesPublicFiguresAndKeepsNamesBelowNativeTop() {
        for (reading, word) in [("めぐろれん", "目黒蓮"), ("いまだみお", "今田美桜"),
                                ("おおたにしょうへい", "大谷翔平"), ("ほしのげん", "星野源")] {
            let names = AiKanaRelatedDictionary.personNames(for: reading)
            XCTAssertTrue(names.contains(word), reading)
            let combined = AiKanaCandidateRanking.combine(reading: reading, native: ["通常変換"],
                exact: [], names: names, predictions: ["長い予測候補"])
            XCTAssertEqual(combined.first, "通常変換")
            XCTAssertLessThan(combined.firstIndex(of: word)!, combined.firstIndex(of: "長い予測候補")!)
        }
    }

    func testEnglishAdjacentTranspositionCorrection() {
        XCTAssertTrue(AiKanaWordPrediction.spellingSuggestions(reading: "keybaord", system: []).contains("keyboard"))
        XCTAssertTrue(AiKanaWordPrediction.spellingSuggestions(reading: "Keybaord", system: []).contains("Keyboard"))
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

    func testCandidateControlsShareCompactRowAndExpandWithoutLosingInput() {
        let h = Harness()
        let close = button(h, "keyboardCollapse")!
        let expand = button(h, "candidateExpand")!
        let reopen = button(h, "keyboardReopen")!
        XCTAssertTrue(close.superview === expand.superview)
        XCTAssertFalse(expand.isEnabled)
        XCTAssertNil(button(h, "networkCandidateAdd"))
        kana(h)
        XCTAssertTrue(expand.isEnabled)
        h.tap(expand)
        XCTAssertTrue(expand.superview?.isHidden ?? false)
        XCTAssertFalse(reopen.isHidden)
        XCTAssertEqual(h.proxy.textView.text, "かな")
        XCTAssertNotNil(h.proxy.textView.markedTextRange)

        func grid(in view: UIView) -> UIView? {
            if view.accessibilityIdentifier == "expandedCandidates" { return view }
            return view.subviews.lazy.compactMap { grid(in: $0) }.first
        }
        let expanded = grid(in: h.controller.view)!
        XCTAssertFalse(expanded.isHidden)
        let add = button(h, "networkCandidateAdd")
        XCTAssertEqual(add?.currentTitle, "候補追加")
        XCTAssertTrue((add?.superview as? UIStackView)?.arrangedSubviews.last === add)
        h.tap(reopen)
        XCTAssertTrue(expanded.isHidden)
        XCTAssertNil(button(h, "networkCandidateAdd"))
        XCTAssertEqual(h.proxy.textView.text, "かな")
        h.tap(expand)
        guard let candidate = buttons(expanded).first(where: { $0.currentTitle == "仮名" }) else {
            return XCTFail("Missing expanded conversion candidate")
        }
        h.tap(candidate)
        XCTAssertEqual(h.proxy.textView.text, "仮名")
        XCTAssertNil(h.proxy.textView.markedTextRange)
        XCTAssertTrue(expanded.isHidden)
        XCTAssertTrue(reopen.isHidden)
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
print('CANDIDATE_FIX_TESTS_PREPARED: compact and expanded candidate UI, English and kana prefix completion')

