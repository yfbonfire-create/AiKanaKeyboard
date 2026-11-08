# AiKanaKeyboard 2.11.0 / Build 20

## Report and scope

Reported on 2.10.1: pressing 候補追加 makes the keyboard disappear. No device crash report has been supplied for this event, so the exact on-device exception is not claimed to be proven.

The candidate-add path previously accessed the remote document UUID and presented a UIAlertController for first-use consent. This release removes both operations from that path. It does not assume that passing the earlier startup test proved that all first-use button paths were safe.

## Manual Google candidate lookup

- Consent and privacy settings use a plain subview inside the keyboard's existing bounds. No modal view controller, extra window, editable text field or focus transfer is used.
- The first press shows the disclosure panel. 同意して取得 sends the current unconfirmed reading; キャンセル sends nothing and preserves the reading.
- Both full access and consent remain required. Network access is never started by ordinary typing or by local English prediction.
- A keyboard-local editing-session identifier replaces the remote document UUID. Every host text/selection change and hide event invalidates pending requests and the consent snapshot; results from a previous editing session are discarded even if the reading later becomes identical.
- Revocation remains available under ⚙ → ネット候補. The result is not saved to conversion learning.
- The shared session identifier is a conservative cancellation mechanism, not permission to inspect or send the surrounding document.

## Offline alphabetic prediction

English layout now retains the current word as marked input instead of committing each letter immediately. From two letters, it displays matching spellings and common English words, then adds bounded completions from the iOS UITextChecker English dictionary on a serial queue. Examples include `and → Android` and `hel → hello / help`.

The existing kana-to-Latin spelling dictionary also matches partial readings, for example `あんど` or `アンド → Android`. It is still a curated spelling dictionary, not arbitrary translation. Kana prefixes use up to 16 spelling suggestions; English candidates are bounded to 80. The system dictionary can return different completions depending on OS dictionary availability.

Tapping a candidate completes the current marked word. Confirm or 無変換 without tapping a completion preserves exactly what was typed. The default English candidate remains the input itself, including after learning a previously selected completion. Capitalization is preserved or adapted to initial-capital/all-capital input.

There is no network request for English completion. Google CGI remains Japanese conversion only; English-only input does not become an automatic Google query.

## Build and tests

The native workflow runs candidate-fix/enable.py before the checked integration scripts. candidate-fix/apply.py modifies the generated controller after prior input and Google integration, and adds two UIKit helper sources. Production Swift files and build logs are retained in the diagnostic artifact.

Existing cold-start, one-tap raw-commit, layout, paired quotes, Google privacy and native Mozc tests remain mandatory. Added tests cover first-use inline consent, cancel, revoke, permission loss, stale consent, no remote identity reads on candidate-add, English completion/selection, raw English confirmation, backspace, case handling, kana prefixes, and the real system dictionary completion call.

A workflow definition or test source alone is not a successful result. Check the run and IPA artifacts. Tests inject the Google transport; a separate fixed-public-word service probe records actual connectivity. iPhone hardware crash resolution and all host app combinations remain unverified until device testing.
