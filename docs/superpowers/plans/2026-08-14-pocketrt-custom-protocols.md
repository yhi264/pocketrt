# PocketRT 自施設の判定基準（D2）実装計画

**仕様**: `app/docs/superpowers/specs/2026-08-14-pocketrt-custom-protocols-design.md`
**ブランチ**: `feature/custom-protocols`
**着手前**: 231 テスト / 30 スイート、String Catalog 295 件（`ja` のみ）

---

## 全体の方針

D1（自施設プリセット）とほぼ同じ問題を判定側で解く。**D1 の実装を可能な限り共有する。**
D1 では永続化まわりで 5 件の欠陥（うち 1 件は復旧不能なクラッシュ）が出た。同じ仕組みを
二重に作れば、同じ欠陥を二度作ることになる。

タスクごとにレビューを通す。レビューが clean になるまで次に進まない。

---

## Task 1: 型と検証

`Core/CustomProtocol.swift` を新規作成する。

```
MetricKey: String, CaseIterable, Codable, Sendable
  r100, r50, d2cm        ← v20 は含めない（仕様 §2.1。アプリが計算・判定していないため）
  displayName / unitLabel を持つ

MetricThreshold: Codable, Sendable, Equatable
  within: Double
  tolerated: Double?

CustomProtocol: Identifiable, Codable, Sendable, Equatable
  id, name, note, thresholds: [MetricKey: MetricThreshold], createdAt
```

検証は `PresetValidator` と同じ構造にする。**文字列版と数値版の両方を持ち、
文字列版が数値版を呼ぶ。** D1 で取り込み経路が検証を迂回してクラッシュした原因が
検証の二重定義だったので、最初から一本化する。

範囲は仕様 §4.3 のとおり。加えて次を検証する。

- `tolerated` があるとき `tolerated > within`。逆だと判定が意味をなさない
- 閾値が 1 つも無い基準は不可。判定に使えない

**テスト**: 各範囲の境界、`tolerated <= within` の拒否、全空の拒否、`isFinite`。

---

## Task 2: 永続化

`Core/CustomProtocolStore.swift` を新規作成する。

**`InstitutionalPresetStore` と同じ形にする。** 具体的には次をすべて満たす。

- Application Support に JSON、`.atomic` 書き込み
- `schemaVersion` を持ち、未対応バージョンは投げる
- **ファイルの不存在だけを `.empty` とし、存在するのに読めない場合は投げる**
  （`FileManager.fileExists` で判定してから `Data(contentsOf:)`）
- 読み取り不能（`unreadableFile`）と内容破損（`corruptedContent`）を分ける

共通化できる部分は `InstitutionalPresetStore` から切り出して共有してよい。ただし
**D1 の挙動を変えないこと。** 変える必要が出たら、そこで止めて報告する。

**テスト**: 不存在で `.empty`、ディレクトリを置いて読めない状態にして投げる、
破損 JSON で投げる、往復（保存→読み込み）で内容が一致。

---

## Task 3: モデル層

`Features/PlanQuality/CustomProtocolStoreModel.swift` を新規作成する。

`PresetStoreModel` と同じ規律を守る。

- `hasStore`（保存先が用意できたか）と `loadFailure`（読めなかったか）を**分ける**
- `hasStore == false` の間は、読み込みを含めて**すべての変更操作を止める**
- `loadFailure` が立っている間は保存しない。読み込みだけを復旧経路として許す
- 保存先が無い状態は読み込みで解除されない

D1 でこの 2 状態を `loadFailure` 1 つで兼ねたために、「復旧成功」と表示しながら登録を
失わせる経路ができた。**最初から分ける。**

**テスト**: `store: nil` で `hasStore == false`、その状態で読み込みが成功を返さない、
読み込み失敗中に保存が走らない、破損からの復旧が読み込みで通る。

---

## Task 4: 判定への組み込み

`Core/ConformityCriteria.swift` に、利用者定義の閾値で判定する経路を足す。

- 既存の `judge(value:none:minor:)` を再利用する。**判定の向きは変えない**
- `tolerated` が無い場合は 2 段階（`within` 未満なら基準内、それ以外は超過）
- 閾値が無い指標は `nil` を返す。**0 や「基準内」にしない**

段階名を出典で分ける。`DeviationLevel` に表示名を 2 系統持たせるか、別の列挙を作るかは
実装者の判断でよい。条件は次のとおり。

| 出典 | 段階名 |
|---|---|
| 公表プロトコル | Per protocol / Minor deviation / Major deviation |
| 利用者定義 | 基準内 / 基準をやや超える / 基準を超える |

**テスト**: 1 段階・2 段階・閾値なしの各挙動、段階名が出典で切り替わること、
公表プロトコル側の段階名が変わっていないこと。

---

## Task 5: 選択肢の再構成

`ProtocolSelection` を D1 の `PresetSelection` と同じ構造に変える。

```
enum ProtocolSelection {
    case none
    case builtIn(BuiltInProtocol)   // 現行の rtog0915 / rtog0813
    case custom(CustomProtocol)
}
```

プルダウンは節を分ける。自施設の基準を先に、内蔵を後に置く（D1 の `PresetSheet` と同じ順）。

`studiedSchedules` / `summary` / `citations` / `selectionDetail` は `builtIn` のみが持つ。
**利用者定義がこれらを持てる形にしない。** 持てる形にすると、出典のないものに
出典欄が生まれる。

**テスト**: 利用者定義が `citations` を持たないこと、線量分割の一致検査が
利用者定義では働かないこと（検討された線量分割という概念が無いため）。

---

## Task 5.5: 判定の配線（2026-08-14 追加）

**当初の計画に欠けていた。** Task 4 で汎用の両側 `judge` を作り、Task 5 で `.custom` を
選べるようにしたが、**選ばれた `CustomProtocol` の閾値を実際の判定に使う配線がどのタスクにも
入っていない。** 実装時に指摘を受けて気づいた。

配線が無いと、`.custom` を選んだとき**帰属は利用者定義に変わるのに、判定は RTOG の数値の
まま出る**。利用者は自施設の基準で判定されたと思い、実際には RTOG の閾値による結果を見る。
**間違った結果が、正しい見た目で出る。**

Task 5 では暫定的に `.custom` の判定を止めてある。ここで解消する。

- `r100Deviation` / `r50Deviation` / `d2cmDeviation` が、選択中のプロトコルに応じて
  判定の基準を切り替える
- `.builtIn` は従来どおり `ConformityCriteria` の表を使う。**判定結果が 1 つも変わらないこと**
- `.custom` は選ばれた `CustomProtocol` の `thresholds` を使い、両側 `judge` を呼ぶ
- 閾値の無い指標は `nil`。**0 や「基準内」にしない**
- 段階名が `.custom` では `customDisplayName` になる

**テスト**: 内蔵の判定結果が不変であること（境界値を含む）、利用者定義の閾値が実際に使われる
こと、閾値の無い指標が判定されないこと、段階名が切り替わること。

---

## Task 6: 編集画面

`Features/PlanQuality/CustomProtocolEditorView.swift` を新規作成する。

`PresetEditorView` に倣う。

- 追加・編集・削除。**削除には確認を挟む**（対象の名前を表示）
- `loadFailure` / `hasStore == false` のとき、警告を**先頭**に出し、操作を無効にする
- 閾値は指標ごとに 2 欄（基準内 / 許容）。**空欄を許す**

**テスト**: ビューのテストは書かない。手順書に項目を追加する。

---

## Task 7: 帰属の表示

- 判定パネル: 利用者定義を選んでいる間、「この判定は利用者が登録した基準によるものです。
  公表されたプロトコルへの適合を示すものではありません」を**常時**出す。折りたたまない
- 公表プロトコル用の文言（「本判定は公表された表の参照であり…」）と**同時に出さない**
- 出典一覧の「品質指標の逸脱判定」節に小節を足し、各件に「出典なし。利用者が登録」を
  オレンジで出す

**テスト**: 2 つの文言が同時に出ないこと、利用者定義選択時に帰属の文言が必ず出ること。

---

## Task 8: 仕上げ

- `docs/manual-tests.md` に §1.6 を新設（編集画面、帰属の表示、保存データ破損時）
- `CHANGELOG.md` の未リリースに追記
- String Catalog を同期（`ja` のみ。`en` は足さない）

---

## 各タスク共通の決まり

- テストを足してから次に進む。`xcodebuild test` を通してからコミット
- 日本語の文言を足したら `cd app && ./tools/sync-strings.sh`
- `Section(_ titleResource:)` を使わない（CI の Xcode 16.4 に無い）
- 素の `String` パラメータに日本語リテラルを渡さない（抽出されない）
- **`LocalizedStringKey` を文字列補間に入れない**（内部表現が画面に出る）
- 検証のためにコードを一時的に書き換えるときは**リポジトリのコピー**で行う
- コミットメッセージは日本語。何を直したかではなく**なぜそれが問題か**を書く

## 完了条件

- 全 9 タスク（Task 5.5 を含む）がレビュー clean で確定
- テストが 231 件から増えており、既存を 1 件も壊していない
- 手動確認（§1.6）を通過
- **G2 提出までは `main` にマージしない。** 提出するのは検証済みの 0.10.0 / build 3
