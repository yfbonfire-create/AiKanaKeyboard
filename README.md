# AiKanaKeyboard v2 — iPhone Japanese keyboard

This repository builds an iOS host app and custom keyboard extension using XcodeGen and GitHub Actions.

## Current direction

- Offline kana-to-kanji conversion using the bundled lexicon and a small built-in dictionary
- Offline synonym and alternative-phrase suggestions, shown with the prefix **類:**
- Learning of selected ordinary conversion candidates
- Japanese kana flick, English and symbol modes
- Phrase storage, editing and clipboard controls
- **No cloud AI candidate requests, AI settings, or API/Secret entry in the iOS keyboard**

## Important accuracy limitation

The current offline dictionary is a **small prototype dictionary**, **not Google Japanese Input** and **not a bundled Mozc engine**. Google's open-source Mozc project originated from Google Japanese Input, but has its own dictionary and build system. iOS integration and all applicable third-party dictionary license notices must be evaluated before any Mozc-based conversion engine can be shipped.

## Build

1. Open `.github/workflows/keyboard-v2.yml` under GitHub Actions.
2. Select **Run workflow**.
3. Download the unsigned IPA artifact from the successful run.
4. Use AltStore and select **Keep App Extensions**. The keyboard extension needs signing as well as the host app.

Do not change the established bundle identifiers without checking available Apple App IDs.

## Privacy

Conversion and synonym suggestions in the iOS keyboard are local. The Cloudflare backend, if still deployed separately, is **not called** by this keyboard version. Removing files from this repository does not delete an independently deployed Cloudflare Worker.

This is an evolving prototype; successful GitHub compilation is not proof of correct operation on an iPhone.
