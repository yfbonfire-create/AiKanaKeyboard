# AiKana 2.10.1 / Build 19: 起動直後の終了対策

## 再現できた不具合

ユーザー報告: 2.10.0のキーボードが一瞬表示されて消える。

2.10.0の実装をコミット `648eba124a9544953822606e756b937fa4970fa9` に固定し、準備済みのUITextViewProxyを注入せず、UIKitの実際の未接続textDocumentProxyで `loadViewIfNeeded()` を実行したところクラッシュしました。

診断実行: https://github.com/yfbonfire-create/AiKanaKeyboard/actions/runs/42455836137
Artifact: `AiKana-2.10.0-cold-start-reproduction` (ID 13607915962)
`startup-outcome.txt`: `2.10.0 unmocked cold-start test outcome: failure`

保存されたシミュレーターのクラッシュレポートの先頭スタック:

```
EXC_BREAKPOINT / SIGTRAP
static UUID._unconditionallyBridgeFromObjectiveC(_:)
KeyboardViewController.synchronizeGoogleContext()  KeyboardViewController.swift:122
KeyboardViewController.refreshCandidates()        KeyboardViewController.swift:1181
KeyboardViewController.viewDidLoad()              KeyboardViewController.swift:575
StartupRegressionTests.testColdStartWithRealUnattachedUIKitProxy()
```

入力先が未接続なのに、Google候補用の状態確認が `documentIdentifier` をSwiftの非optionalなUUIDとして読み取り、nilのObjective-C値を強制変換していました。通信自体ではなく、起動時の入力先情報取得で落ちています。

これはシミュレーターで再現したコード上の不具合です。ユーザー実機のクラッシュログを受け取って解析したという意味ではありません。

## 修正

- 起動時・空の入力・通常入力ではGoogle用の入力先UUIDを読み取らない。
- 入力先UUIDの比較は「候補追加」の明示操作で取得した場合だけ行う。
- 公開API `documentIdentifier` のObjective-C戻り値をoptionalとして確認し、nilをSwift UUIDへ強制変換しない。
- 入力先が準備できていなければGoogle取得を開始せず、案内のみ表示する。
- 未確定の読みや入力先・選択位置が変化したときの通信中止、古い結果の破棄、同意とフルアクセスの確認は維持する。
- Mozc、通信不要の英字候補、手動Google候補、キー配置、無変換の確定処理は削除しない。

## 検証の追加

`startup-fix/prepare_startup_tests.py` で以下を追加しています。

1. 起動時に入力先UUIDを読み取らず、文字入力・送信を行わずに20キーを構築できる。
2. viewDidLoad前のtextDidChange/selectionDidChangeでも入力先UUIDを読み取らない。
3. 模擬入力先を注入せず、実際の未接続UIKitプロキシで起動できる。
4. 未接続状態・同意なしで表示と非表示を繰り返してもクラッシュしない。

IPA生成は上記の起動テスト、既存の無変換・キー配置・Googleプライバシー・英字候補テスト、および実辞書でのMozc検証をすべて通過した場合に限ります。実行中の段階でIPA完成や実機での完全解消を宣言しないでください。

## インストール

Build AiKana with Native Mozc の `AiKanaKeyboard-2.10.1-native-Mozc-unsigned-IPA` を使用します。Sideloadlyでは同じアカウントと設定で、キーボード拡張を保持して上書きします。アプリ削除や学習・定型文の初期化は今回の修正手順には含めません。

実機での最終確認は別途必要です。表示が安定し、候補欄が `AiKana 2.10.1` になっていることを確認してください。
