# AiKanaKeyboard v2 — iPhone Japanese keyboard

This repository builds an iOS host app and custom keyboard extension using XcodeGen and GitHub Actions.

## Current direction

- Offline kana-to-kanji conversion using an extracted **Mozc OSS dictionary** at build time (up to 100,000 readings / three candidates each), plus built-in fallback words
- Offline synonym and alternative-phrase suggestions, shown with the prefix **類:**
- Learning of selected ordinary conversion candidates
- Japanese kana flick, English and symbol modes
- Inline composition display at the host text cursor using iOS marked-text support; choosing a candidate replaces and commits the marked reading
- Phrase manager in the host app with drag reordering, swipe deletion, adding, and explicit clipboard sync to the keyboard extension
- **No cloud AI candidate requests, AI settings, or API/Secret entry in the iOS keyboard**

## Important accuracy limitation

**Mozc's open-source dictionary data is imported** at build time into the iOS extension, but **the native Mozc C++ conversion engine is NOT linked**. The app currently uses an exact-reading dictionary lookup rather than Mozc's full segmentation, ranking and predictive conversion. Mozc has a different OSS dictionary from proprietary Google Japanese Input. The upstream Mozc license and dictionary notices are packaged into the extension as `mozc-dictionary-notices.txt`. The importer runs in `scripts/import_mozc_dictionary.py` and requires GitHub Actions network access to fetch upstream Mozc source.

## Build

1. Open `.github/workflows/keyboard-v2.yml` under GitHub Actions.
2. Select **Run workflow**.
3. Download the unsigned IPA artifact from the successful run.
4. Use Sideloadly or another signer and **keep the keyboard extension**. Do not enable Remove App Extensions.

Do not change the established bundle identifiers without checking available Apple App IDs.

## Privacy

Conversion and synonym suggestions in the iOS keyboard are local. The Cloudflare backend, if still deployed separately, is **not called** by this keyboard version. Removing files from this repository does not delete an independently deployed Cloudflare Worker.

This is an evolving prototype; successful GitHub compilation is not proof of correct operation on an iPhone.

## Mozc dictionary integration

During the unsigned-IPA workflow, a sparse checkout of the official [Mozc project](https://github.com/google/mozc) is used to import `src/data/dictionary_oss/dictionary00.txt` through `dictionary09.txt` into `KeyboardExtension/lexicon.tsv`. The importer selects a bounded set of low-cost entries to limit the keyboard extension's memory use and keeps the original sample dictionary readings for tests. Dictionary and third-party attribution is bundled. **This does not yet enable sentence conversion, context-aware segmentation, or native Mozc C++ conversion.**

## v2.2.0 input fixes and conversion staging

- The Japanese **゛小** key cycles small kana and voiced/semi-voiced alternatives where available (e.g. あ → ぁ → あ, つ → っ → づ → つ, は → ば → ぱ → は).
- **、。** now inserts only one punctuation symbol on tap (、). Flick left/right produces 。, up produces ？, and down produces ！.
- Long readings can now receive experimental multi-word suggestions from `MozcDictionarySegmenter.swift`, powered by the bundled Mozc dictionary data. These are locally ranked heuristics, **not Mozc's native converter**.
- Regression tests in the IPA build cover kana variants, punctuation mappings and offline phrase segmentation.
- Native Mozc C++ iOS feasibility is isolated in `.github/workflows/mozc-ios-engine-probe.yml`; it can be started manually and does not alter or gate the working IPA. Its existence does **not** imply that native Mozc has been compiled or embedded yet.

## Saved phrase manager

The host app now includes a phrase list screen. Tap **Edit** to reorder with drag handles or delete rows with a swipe; use **+** to add phrases.

To keep this compatible with free Apple ID sideloading, the host app and keyboard extension do not rely on the restricted App Groups entitlement. After changing the list, tap **キーボードへ反映** in the host app. Then open the AiKana keyboard, open **定型文**, and tap **同期**. The phrase list is transferred as a JSON payload through the system pasteboard after the user's explicit action. The extension stores its own local copy and keeps the saved order.

This is a manual sync step; changes made in the host app do not appear in the keyboard until **同期** is tapped.

## AiKanaKeyboard 2.5.0 (candidate-focused preview)

- Local Japanese kana-to-kanji suggestions remain backed by Mozc OSS dictionary **data** (not the native Mozc C++ engine).
- A new curated offline synonym lexicon extends the number of relevant rephrasing suggestions; unknown input does not receive invented suggestions.
- Conversion suggestions are cached for the active reading to avoid recalculating multi-word segmentation during every rendering pass.
- The normal keyboard displays two horizontally scrolling synonym/rephrasing lanes and a third horizontally scrolling conversion lane.
- Swipe down or tap the candidate panel handle to fold the keys and browse a vertically scrolling, dense candidate list. Short candidates can display in three columns; longer phrases in two columns. Tap the keyboard button to reopen.
- The host app manages saved phrases in two columns with reorder/delete; sync to the keyboard explicitly using clipboard export and **定型文 → 同期** (free Apple ID sideloading does not grant App Groups by default).
- The settings gear supports clipboard paste on upward flick, date/time formats on left flick, and a utility menu on tap.
- Version 2.5.0 Build 10 is unsigned and must be installed with the keyboard extension retained in Sideloadly.

Important: compilation on GitHub Actions and the iPhone installation/reliability check are separate steps. The native Mozc engine has **not** been integrated and iOS keyboard performance should be tested on device before considering it production-ready.
