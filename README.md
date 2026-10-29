# AiKana Keyboard v0.2 - GitHub Actions build scaffold

This repository contains an iOS host app, a custom keyboard extension, an XcodeGen project specification and a GitHub Actions macOS workflow.

## Steps
1. Create a **private** GitHub repository named `AiKanaKeyboard`.
2. Upload the **contents of this folder** to the repository root (include `.github/workflows/build.yml`).
3. Go to **Actions → iOS unsigned build → Run workflow** (or push to main).
4. If the workflow succeeds, download the `AiKanaKeyboard-unsigned-ipa` artifact and extract its ZIP container to obtain the `.ipa`.

## Important limitations
- The IPA is **unsigned**. Successful compilation does not prove it can be installed using a free Apple ID/AltStore; the keyboard extension requires its own provisioning/signing support. Do not assume AltStore can sign this bundle until tested.
- The keyboard code is an **unverified prototype**, not a working IME. No kanji conversion, AI suggestions, learning, or phrase editing is implemented.
- The paste feature may be restricted by iOS permissions; `RequestsOpenAccess` is false by default to avoid granting network access unnecessarily.
- GitHub Actions macOS minutes and availability depend on current GitHub plan and usage. Private repositories can consume included minutes.
- No Apple credentials or secrets are needed for this unsigned compile test. Never commit passwords or API keys.
