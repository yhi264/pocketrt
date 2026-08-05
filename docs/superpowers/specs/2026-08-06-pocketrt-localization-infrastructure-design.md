# PocketRT ローカライズ基盤（D3a）設計仕様

**日付**: 2026-08-06
**バックログ**: D3a（D3「英語翻訳の投入」を基盤と翻訳に分割したうちの基盤）
**ゴール**: アプリの全ユーザー可視文字列が String Catalog に載り、その状態が機械的に維持されるようにする。英訳は行わない。

---

## 1. 背景

### 1.1 なぜ今か

英語対応そのものは学会発表の必須要件ではない。着手の理由は2つある。

第一に、医学的なソフトウェアを名乗る以上、英語対応は備えるべき機能である。

第二に、機能を追加するほど後から辻褄を合わせる対象が増える。文字列が少ないうちに基盤を入れれば、以後の機能は最初からローカライズ可能な形で書ける。

### 1.2 D3 を分割した理由

「早いほど安い」が成り立つのは基盤についてであり、翻訳については逆に働く。日本語が変わるたびに訳し直すことになり、訳文の臨床的な正しさは毎回検証が要る。

日本語がこれから変わることが確定している箇所が2つある。

- **「本アプリが扱わないこと」章**（`ReferenceContent.swift`）の情報設計が判断保留である。8セクション中で最も長く、最も微妙な文章を含む
- **D1（自施設の基準の入力）** が、判定の権威を区別する文言を新たに必要とする。「利用者が入れた基準による判定であって公表プロトコル準拠ではない」ことを誤読なく伝える必要があり、翻訳の難度が高い

したがって英訳（D3b）は、初回のグローバルリリースを固める段階で行う。

### 1.3 現状の欠陥

ROADMAP は「基盤は完了済み。String Catalog に 53 件抽出済みで、`en` を足すだけ」としていたが、3点とも事実と異なる。

**文字列抽出がビルドで動いていない。** `project.yml` が `SWIFT_EMIT_LOC_STRINGS` を設定していないため、xcodegen が生成するプロジェクトでは値が `NO` になる。`.stringsdata` が生成されず、抽出系が一切機能しない。

**抽出済みの 53 件は文章監査（`576a9d1`）より前のものである。** 「教育・参考目的」（中黒つきの旧版）、「担当医師・物理士の判断」（「医学物理士」への修正前）などが凍結されている。

**53 件はアプリの UI 文字列のごく一部である。** タブ名、品質タブのラベル、プライバシーポリシーの 9 文、カレンダーの記号と凡例（`05f18e6` で修正したもの）がいずれも含まれない。実際の抽出対象は 143 件である。

この欠陥は英語対応の有無と無関係に現在進行形である。今この瞬間も、新しく書いた `Text("リテラル")` はカタログに入らない。

---

## 2. 実測結果

抽出可否は推測せず、目印文字列を仕込んだ一時ファイルをビルドし、生成された `.stringsdata` を直接読んで確認した。本プロジェクトは同じ機構で2度 silent failure を起こしているため、この確認手順を経ずに設計してはならない。

### 2.1 書き方ごとの抽出可否

| 書き方 | 抽出 | 備考 |
|---|---|---|
| `Text("リテラル")` | ✅ | 対照 |
| `String(localized: "リテラル")` | ✅ | `PresetCategory.displayName` の既存パターンは正しい |
| `LocalizedStringResource("リテラル")` | ✅ | |
| `let x: LocalizedStringResource` にリテラルを渡す | ✅ | **データ表に直接書ける。本設計の鍵** |
| `let x: LocalizedStringKey` | ✅ | ただし非 `Sendable` で Swift 6 の `static let` に置けない |
| `let x: String` | ❌ | 現状のプリセット名などが該当 |

### 2.2 判明した制約

**`LocalizedStringResource` は `Hashable` に準拠しない。** 保持する struct は合成 `Hashable` を失うため、`==` と `hash(into:)` を手書きする必要がある。これは既存の `FractionationPreset`（`Models.swift:115-116`）がすでに採っている書き方である。

**`.xcstrings` は `xcodebuild` では更新されない。** `SWIFT_EMIT_LOC_STRINGS=YES` は `.stringsdata` の生成までを行い、カタログへの反映は Xcode.app の役割である。コマンドラインでは `xcstringstool sync` が代替となる。

**`xcstringstool sync` は xcstrings のファイル名をテーブル名と照合する。** `Localizable.xcstrings` は table `Localizable` に対応する。名前が一致しないと、既存エントリが全て stale として削除され、新規は一件も追加されない（実測で確認）。

### 2.3 同期を実行した結果

現行コードに対して `sync` を実行すると、カタログは **53 件から 143 件**になる。新規 99 件、stale 9 件。stale の内訳は文章監査で修正した旧文言と、書式が変わった 4 件である。

143 件は素の `String` のモデル層フィールドを含まない。それらを型変更した後はさらに増える。

---

## 3. 設計

### 3.1 ビルド設定

`project.yml` の `settings.base` に次を追加する。

```yaml
    SWIFT_EMIT_LOC_STRINGS: YES
```

これがないと `.stringsdata` が生成されず、以降の全てが機能しない。本設計の前提である。

### 3.2 モデル層の型変更

素の `String` で保持しているユーザー可視文字列を `LocalizedStringResource` に変える。

| 対象 | 現在 | 変更後 | 件数 |
|---|---|---|---|
| `FractionationPreset.site` | `String` | `LocalizedStringResource` | 23 |
| `FractionationPreset.note` | `String?` | `LocalizedStringResource?` | 2 |
| `AlphaBetaPreset.label` | `String` | `LocalizedStringResource` | 8 |
| `AlphaBetaPreset.note` | `String?` | `LocalizedStringResource?` | 4 |
| `Citation.unsourcedNote` | `String?` | `LocalizedStringResource?` | 6 |
| `ReferenceSection.title` | `String` | `LocalizedStringResource` | 8 |
| `ReferenceSection.body` | `String` | `LocalizedStringResource` | 8 |

`AlphaBetaPreset` と `Citation` は合成 `Hashable` を失うため、`id` ベースの実装を手書きする。

```swift
static func == (lhs: Citation, rhs: Citation) -> Bool { lhs.id == rhs.id }
func hash(into hasher: inout Hasher) { hasher.combine(id) }
```

`Citation.formattedReference` は `unsourcedNote` を返す分岐を持つため、その箇所だけ `String(localized:)` で解決する。

```swift
var formattedReference: String {
    guard hasPrimarySource else {
        return unsourcedNote.map { String(localized: $0) } ?? ""
    }
    return "\(authors) \(journal). \(year)."
}
```

#### 変更しないもの

- **`PresetCategory.displayName`**：すでに `String(localized:)` で正しい
- **`FractionationPreset.regimenLabel`**：`"60 Gy / 30 Fr"` は数値と単位のみで翻訳対象ではない
- **`Citation` の書誌情報**（`authors`, `title`, `journal`, `year`, `shortLabel`）：文献の書誌は翻訳しない
- **`ReferenceSection.formula`**：数式は言語非依存
- **`ReferenceSection.id`**：言語非依存の安定キーとして使っている

### 3.3 カタログ同期の自動化

`tools/sync-strings.sh` を新設する。処理は3段。

1. `xcodegen generate` の後、アプリターゲットをビルドする（`SWIFT_EMIT_LOC_STRINGS` は `project.yml` で有効）
2. DerivedData から `.stringsdata` を収集する
3. `xcstringstool sync PocketRT/Localizable.xcstrings --stringsdata <各ファイル>` を実行する

引数はファイルごとに `--stringsdata` を繰り返す形式である。空白区切りの一括指定は受け付けられない（実測で確認）。

スクリプトはエラーハンドリングとロギングを備え、shebang と実行権限を持つ。docコメントは日本語、コード内コメントは英語とする。

### 3.4 CI 検査

CI に同期の鮮度検査を追加する。`tools/sync-strings.sh` を実行し、**抽出されたキーがコミット済みカタログに含まれているか**を判定する。

> **実装時の訂正（2026-08-06）**: 当初は `git diff --exit-code` による厳密な差分検査を設計したが、
> **抽出されるキーの集合は Xcode のバージョンでわずかに異なる**ことが CI で判明した。
> 手元の 26.3 は `"%@ (%lld)"` を出すが、ランナーの 16.4 は出さない。完全一致を要求すると、
> コードが正しくてもランナーの Xcode が変わるだけで落ちる。捕まえたいのは
> 「抽出されたのにカタログに無い」＝翻訳不能な文字列がある状態なので、包含で判定する。
> 逆向き（カタログにあるがこのランナーでは抽出されない）は通知にとどめる。

差分が出るということは、コミットされたカタログがコードより古いことを意味する。今回の 53 件の凍結は、この検査がなかったために起きた。

`manual-tests.md` §5.5 の grep 検査は引き続き必要である。役割が異なる。

| 検査 | 捕まえるもの |
|---|---|
| grep（`manual-tests.md` §5.5） | `Text(変数)` が非ローカライズのオーバーロードに解決される誤り |
| CI の同期検査（本設計） | カタログがコードより古いこと |

grep は「そもそも抽出対象になっていない」書き方を捕まえ、CI 検査は「抽出対象だがカタログに反映されていない」状態を捕まえる。両方が要る。

### 3.5 公開リポジトリへの同期対象

`tools/sync-strings.sh` を公開リポジトリの同期対象に加える。CI がこれを実行するため必須である。

---

## 4. 影響範囲

呼び出し側は 8 箇所である。

```
ReferenceView.swift:7        Section(section.title)
ReferenceView.swift:19       Text(section.body)
CitationListView.swift:11    Text(p.site)
CitationListView.swift:58    Text(citation.unsourcedNote ?? "")
AlphaBetaPicker.swift:16     Text(preset.label)
PresetSheet.swift:19         Text(p.site)
PresetSheet.swift:30         Text(note)（FractionationPreset.note）
Citation.swift:48            formattedReference の unsourcedNote 分岐
```

`Section(section.title)` は `LocalizedStringKey` を取る初期化子であるため、`LocalizedStringResource` をそのまま渡せない可能性がある。渡せない場合は `Section { ... } header: { Text(section.title) }` の形に書き換える。

テスト側の参照は `CitationTests.swift` の 2 箇所（22 行目、51 行目）で、いずれも `!= nil` の判定であるため型変更の影響を受けない。

---

## 5. 非ゴール

- **英訳（D3b）**：`en` はカタログに追加しない。D3a 完了時点でカタログは `ja` のみであり、アプリの表示は現状と一切変わらない
- **臨床用語の英語表記の方針**：D3b で決める
- **「本アプリが扱わないこと」章の情報設計**：判断保留のまま。本設計は文言を変更しない
- **`manual-tests.md` §5.5 の grep 検査の変更**：役割が異なるため存置する

---

## 6. 検証

| # | 内容 | 方法 |
|---|---|---|
| 1 | 既存テストが全通過する | `xcodebuild test` で 107 件 |
| 2 | `.stringsdata` が生成される | ビルド後に DerivedData を確認 |
| 3 | 同期後のカタログが 143 件を超える | `xcstringstool` 実行後にキー数を数える |
| 4 | stale 9 件（旧文言）が消える | `教育・参考目的` `担当医師・物理士の判断` がカタログにないこと |
| 5 | モデル層の 59 件が新たに載る | プリセット名 23、プリセット注記 2、α/β ラベル 8、α/β 注記 4、出典注記 6、解説 title 8、解説 body 8 |
| 6 | 表示が変わらない | シミュレータで全タブと情報画面を確認 |
| 7 | CI 検査が機能する | カタログを意図的に古くして CI が失敗することを確認 |

検証 7 は、検査そのものが動くことの確認である。検査を入れたが実は何も見ていなかった、という事態を防ぐ。

---

## 7. リスク

**`Section(LocalizedStringResource)` が存在しない可能性がある。** 影響は 1 箇所で、`header:` を使う形に書き換えれば解決する。実装時に判明する。

**`xcstringstool sync` の挙動が Xcode のバージョンに依存する。**（実装時に現実化した。§3.4 の訂正を参照） 本設計は Xcode 26.3（実測環境）の挙動に基づく。CI のランナーが別バージョンの場合、同期結果が一致せず検査が誤って失敗しうる。CI で最初に失敗した場合は、ランナーの Xcode バージョンを確認する。

**カタログの差分がレビューしにくい。** `.xcstrings` は JSON であり、143 件超のエントリが1ファイルに入る。型変更のコミットと同期のコミットを分けることで、差分の意味を追えるようにする。
