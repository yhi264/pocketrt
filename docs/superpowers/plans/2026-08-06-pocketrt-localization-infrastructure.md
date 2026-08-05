# PocketRT ローカライズ基盤（D3a）実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** アプリの全ユーザー可視文字列が String Catalog に載り、その状態が CI で機械的に維持されるようにする。英訳は行わない。

**Architecture:** ビルド設定 `SWIFT_EMIT_LOC_STRINGS` を有効にして `.stringsdata` を生成させ、モデル層の素の `String` を `LocalizedStringResource` に変え、`xcstringstool sync` を包むスクリプトでカタログを更新する。CI はそのスクリプトを実行して差分が出たら失敗する。

**Tech Stack:** Swift 6 / SwiftUI / iOS 18+ / Swift Testing / xcodegen / xcstringstool（Xcode 26.3）

**Spec:** `app/docs/superpowers/specs/2026-08-06-pocketrt-localization-infrastructure-design.md`

## Global Constraints

- 作業ディレクトリは `app/` である。`project.yml` が真であり、`.xcodeproj` は `xcodegen generate` で生成する。手で編集しない。
- **アプリの表示を変えてはならない。** 本計画は日本語の文言を一切変更しない。`en` はカタログに追加しない。
- Swift 6 の strict concurrency 下で書く。`LocalizedStringKey` は非 `Sendable` なので `static` プロパティに使えない。
- `LocalizedStringResource` は `Hashable` に準拠しない。保持する struct は `id` ベースの `==` と `hash(into:)` を手書きする（既存の `FractionationPreset` と同じ形）。
- 翻訳対象にしないもの: `Citation` の書誌情報（`authors` / `title` / `journal` / `year` / `shortLabel`）、`ReferenceSection.formula`、`ReferenceSection.id`、`FractionationPreset.regimenLabel`、`PresetCategory`（すでに `String(localized:)` で正しい）。
- テストは Swift Testing（`@Suite` / `@Test` / `#expect`）で書く。既存 107 件を壊さない。
- スクリプトは shebang と実行権限を持ち、エラーハンドリングを備える。docコメントは日本語、コード内コメントは英語。
- コミットメッセージは日本語。

---

## ファイル構成

| ファイル | 責務 | 変更 |
|---|---|---|
| `app/project.yml` | ビルド設定の真 | `SWIFT_EMIT_LOC_STRINGS: YES` を追加 |
| `app/tools/sync-strings.sh` | ビルドして `.stringsdata` を集め、カタログを同期する | 新規 |
| `app/PocketRT/Core/Models.swift` | `AlphaBetaPreset` / `FractionationPreset` の定義 | 4 フィールドの型変更 |
| `app/PocketRT/Core/Citation.swift` | `Citation` の定義 | `unsourcedNote` の型変更 |
| `app/PocketRT/Features/Reference/ReferenceContent.swift` | 解説 8 セクションの定義 | `ReferenceSection` の 2 フィールドの型変更 |
| `app/PocketRT/Shared/AlphaBetaPicker.swift` | α/β プリセットの Menu | 呼び出し側の追従 |
| `app/PocketRT/Shared/PresetSheet.swift` | 線量分割プリセットの選択シート | 呼び出し側の追従 |
| `app/PocketRT/Features/Reference/CitationListView.swift` | 出典一覧 | 呼び出し側の追従 |
| `app/PocketRT/Features/Reference/ReferenceView.swift` | 解説画面 | 呼び出し側の追従 |
| `app/PocketRT/Localizable.xcstrings` | String Catalog | スクリプトが再生成 |
| `app/PocketRTTests/LocalizationModelTests.swift` | 型変更で挙動が変わっていないことの回帰テスト | 新規 |
| `app/docs/manual-tests.md` | 手動確認の手順書 | カタログ同期の手順を追加 |
| 公開リポジトリ `.github/workflows/ci.yml` | CI | 同期の鮮度検査を追加（付録 A。タスクではなくコントローラが実施） |

---

## Task 1: 文字列抽出を有効にして同期スクリプトを作る

現行コードのまま、カタログを 53 件から 143 件に更新する。型変更はまだ行わない。この時点で「カタログが古い」という既存の欠陥が解消する。

**Files:**
- Modify: `app/project.yml`
- Create: `app/tools/sync-strings.sh`
- Modify: `app/PocketRT/Localizable.xcstrings`（スクリプトが書き換える）

**Interfaces:**
- Consumes: なし
- Produces: `app/tools/sync-strings.sh`。引数なしで実行し、`app/PocketRT/Localizable.xcstrings` を更新する。成功時は終了コード 0。後続タスクと CI がこれを呼ぶ。

- [ ] **Step 1: 現状のカタログのキー数を記録する**

```bash
cd app
python3 -c "
import json
print('変更前:', len(json.load(open('PocketRT/Localizable.xcstrings'))['strings']), '件')
"
```

Expected: `変更前: 53 件`

- [ ] **Step 2: ビルド設定を追加する**

`app/project.yml` の `settings.base` に1行足す。`SWIFT_VERSION` の直後に置く。

```yaml
settings:
  base:
    SWIFT_VERSION: "6.0"
    # String Catalog への抽出には .stringsdata の生成が要る。
    # 既定は NO で、無効のままだと Text("リテラル") すらカタログに入らない。
    SWIFT_EMIT_LOC_STRINGS: YES
    MARKETING_VERSION: "0.9.1"
```

- [ ] **Step 3: 設定が効いていることを確かめる**

```bash
cd app
xcodegen generate
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT -showBuildSettings 2>/dev/null | grep SWIFT_EMIT_LOC_STRINGS
```

Expected: `SWIFT_EMIT_LOC_STRINGS = YES`

- [ ] **Step 4: 同期スクリプトを作る**

`app/tools/sync-strings.sh` を次の内容で作る。

```bash
#!/bin/bash
#
# String Catalog（PocketRT/Localizable.xcstrings）をソースコードと同期する。
#
# xcodebuild は .stringsdata を生成するだけで、カタログへの反映は行わない
# （それは Xcode.app の役割）。コマンドラインでは xcstringstool sync が代替となる。
# CI はこのスクリプトを実行し、差分が出たらカタログが古いと判断して失敗する。
#
# 使い方: app/ ディレクトリから ./tools/sync-strings.sh
set -euo pipefail

cd "$(dirname "$0")/.."

CATALOG="PocketRT/Localizable.xcstrings"

if [ ! -f "$CATALOG" ]; then
  echo "error: $CATALOG が見つかりません" >&2
  exit 1
fi

echo "==> プロジェクトを生成"
xcodegen generate

# Pick an available iPhone simulator at runtime; names differ by Xcode version.
echo "==> シミュレータを選択"
SIM=$(xcrun simctl list devices available \
      | grep -oE '^ +iPhone [^(]+' \
      | sed 's/^ *//; s/ *$//' \
      | head -1)
if [ -z "$SIM" ]; then
  echo "error: 利用可能な iPhone シミュレータが見つかりません" >&2
  xcrun simctl list devices available >&2
  exit 1
fi
echo "    $SIM"

echo "==> ビルド（.stringsdata の生成）"
BUILD_LOG=$(mktemp)
trap 'rm -f "$BUILD_LOG"' EXIT
if ! xcodebuild build \
      -project PocketRT.xcodeproj \
      -scheme PocketRT \
      -destination "platform=iOS Simulator,name=$SIM" \
      CODE_SIGNING_ALLOWED=NO > "$BUILD_LOG" 2>&1; then
  echo "error: ビルドに失敗しました" >&2
  tail -40 "$BUILD_LOG" >&2
  exit 1
fi

# BUILD_DIR points at .../Build/Products; .stringsdata lives under Intermediates.noindex.
BUILD_DIR=$(xcodebuild -project PocketRT.xcodeproj -scheme PocketRT -showBuildSettings 2>/dev/null \
            | awk -F' = ' '/ BUILD_DIR = /{print $2; exit}')
if [ -z "$BUILD_DIR" ]; then
  echo "error: BUILD_DIR を特定できません" >&2
  exit 1
fi
DERIVED_ROOT="${BUILD_DIR%/Build/Products}"

echo "==> .stringsdata を収集"
ARGS=()
while IFS= read -r f; do
  ARGS+=(--stringsdata "$f")
done < <(find "$DERIVED_ROOT/Build/Intermediates.noindex" -name '*.stringsdata' 2>/dev/null)

if [ ${#ARGS[@]} -eq 0 ]; then
  echo "error: .stringsdata が1件も見つかりません。SWIFT_EMIT_LOC_STRINGS が YES か確認してください" >&2
  exit 1
fi
echo "    $(( ${#ARGS[@]} / 2 )) ファイル"

# xcstringstool matches the .xcstrings filename against the table name recorded
# in the .stringsdata (here: "Localizable"). A renamed copy silently drops
# every entry, so always sync the file in place.
echo "==> カタログを同期"
xcrun xcstringstool sync "$CATALOG" "${ARGS[@]}"

echo "==> 完了: $(python3 -c "import json,sys; print(len(json.load(open('$CATALOG'))['strings']))") 件"
```

- [ ] **Step 5: 実行権限を付けて動かす**

```bash
cd app
chmod +x tools/sync-strings.sh
./tools/sync-strings.sh
```

Expected: 最終行が `==> 完了: 143 件`

- [ ] **Step 6: 古い文言が消え、新しい文言が入ったことを確かめる**

```bash
cd app
python3 -c "
import json
ks = set(json.load(open('PocketRT/Localizable.xcstrings'))['strings'])
gone = ['本アプリは放射線治療領域の生物学的等価線量(BED/EQD2)などの計算を補助する**教育・参考目的**のツールです。',
        '• 担当医師・物理士の判断']
added = ['スケジュール', 'プリセットから選ぶ']
for k in gone:
    print(('✅ 消えた   ' if k not in ks else '❌ 残っている'), k[:40])
for k in added:
    print(('✅ 入った   ' if k in ks else '❌ 入っていない'), k[:40])
print('合計:', len(ks), '件')
"
```

Expected: 4 行すべて ✅、`合計: 143 件`

- [ ] **Step 7: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 107 tests in 19 suites passed` と `** TEST SUCCEEDED **`

シミュレータ名 `iPhone 17` が存在しない環境では `xcrun simctl list devices available | grep iPhone` で利用可能な名前に読み替える。

- [ ] **Step 8: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/project.yml app/tools/sync-strings.sh app/PocketRT/Localizable.xcstrings
git commit -m "fix: 文字列抽出を有効にし、String Catalog をコードと同期した

SWIFT_EMIT_LOC_STRINGS の既定は NO で、無効のままでは Text(\"リテラル\")
すらカタログに入らなかった。カタログは文章監査より前の 53 件で凍結しており、
「教育・参考目的」などの旧文言が残っていた。

xcodebuild は .stringsdata を生成するだけでカタログを更新しないため、
xcstringstool sync を包むスクリプトを追加した。53 件から 143 件になった。"
```

---

## Task 2: AlphaBetaPreset と FractionationPreset の文字列を型変更する

**Files:**
- Modify: `app/PocketRT/Core/Models.swift`
- Modify: `app/PocketRT/Shared/AlphaBetaPicker.swift:16`
- Modify: `app/PocketRT/Shared/PresetSheet.swift:19,30`
- Modify: `app/PocketRT/Features/Reference/CitationListView.swift:11`
- Create: `app/PocketRTTests/LocalizationModelTests.swift`

**Interfaces:**
- Consumes: Task 1 の `app/tools/sync-strings.sh`
- Produces:
  - `AlphaBetaPreset.label: LocalizedStringResource`
  - `AlphaBetaPreset.note: LocalizedStringResource?`
  - `FractionationPreset.site: LocalizedStringResource`
  - `FractionationPreset.note: LocalizedStringResource?`
  - `AlphaBetaPreset` は `id` ベースの `==` と `hash(into:)` を持つ

- [ ] **Step 1: 回帰テストを書く**

型変更でデータが欠けないことを見張るテストを新規ファイルに書く。`app/PocketRTTests/LocalizationModelTests.swift`：

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("ローカライズ化した文字列が値として保たれている")
struct LocalizationModelTests {

    @Test("α/β プリセットは 8 件で、うち 4 件が注記を持つ")
    func alphaBetaPresetCounts() {
        #expect(AlphaBetaPresets.all.count == 8)
        #expect(AlphaBetaPresets.all.filter { $0.note != nil }.count == 4)
    }

    @Test("α/β プリセットのラベルは空でない")
    func alphaBetaLabelsAreNonEmpty() {
        for p in AlphaBetaPresets.all {
            #expect(!String(localized: p.label).isEmpty)
        }
    }

    @Test("腫瘍（一般）の α/β は 10 で注記はデフォルト")
    func tumourGeneralPreset() {
        let p = AlphaBetaPresets.all.first { String(localized: $0.label) == "腫瘍（一般）" }
        #expect(p != nil)
        #expect(p?.value == 10)
        #expect(p.flatMap { $0.note.map { String(localized: $0) } } == "デフォルト")
    }

    @Test("線量分割プリセットは 23 件で、うち 2 件が注記を持つ")
    func fractionationPresetCounts() {
        #expect(FractionationPresets.all.count == 23)
        #expect(FractionationPresets.all.filter { $0.note != nil }.count == 2)
    }

    @Test("線量分割プリセットの部位名は空でない")
    func presetSitesAreNonEmpty() {
        for p in FractionationPresets.all {
            #expect(!String(localized: p.site).isEmpty)
        }
    }

    @Test("頭頸部根治は 70 Gy / 35 Fr")
    func headNeckPreset() {
        let p = FractionationPresets.all.first { String(localized: $0.site) == "頭頸部根治" }
        #expect(p != nil)
        #expect(p?.totalDose == 70.0)
        #expect(p?.fractions == 35)
    }

    @Test("AlphaBetaPreset は id で等価判定される")
    func alphaBetaEquatableByID() {
        let id = UUID()
        let a = AlphaBetaPreset(id: id, label: "A", value: 1)
        let b = AlphaBetaPreset(id: id, label: "B", value: 2)
        #expect(a == b)
        #expect(Set([a, b]).count == 1)
    }
}
```

- [ ] **Step 2: テストが失敗することを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|TEST FAILED" | head -5
```

Expected: `String(localized: p.label)` が `String` に適用できずコンパイルエラーになる（`label` がまだ `String` のため）

- [ ] **Step 3: Models.swift の型を変える**

`AlphaBetaPreset` を次に置き換える。`Hashable` を外し、`id` ベースの実装を extension で与える。

```swift
/// α/β プリセット（早見表用）
///
/// `label` と `note` は `LocalizedStringResource` で保持する。
/// 素の `String` だと String Catalog に抽出されない。
struct AlphaBetaPreset: Identifiable {
    let id: UUID
    let label: LocalizedStringResource   // "腫瘍（一般）"
    let value: Double                    // 10.0
    let note: LocalizedStringResource?   // "デフォルト"

    init(id: UUID = UUID(), label: LocalizedStringResource, value: Double, note: LocalizedStringResource? = nil) {
        self.id = id
        self.label = label
        self.value = value
        self.note = note
    }
}

// LocalizedStringResource は Hashable に準拠しないため、合成できない。
// FractionationPreset と同じく id で同一性を決める。
extension AlphaBetaPreset: Hashable {
    static func == (lhs: AlphaBetaPreset, rhs: AlphaBetaPreset) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
```

`FractionationPreset` の 2 つのフィールドと `init` の引数の型を変える。他の行は触らない。

```swift
    let site: LocalizedStringResource           // "頭頸部根治"
```

```swift
    let note: LocalizedStringResource?
```

```swift
    init(
        id: UUID = UUID(),
        category: PresetCategory,
        site: LocalizedStringResource,
        totalDose: Double,
        fractions: Int,
        recommendedAlphaBeta: Double,
        citations: [Citation],
        note: LocalizedStringResource? = nil
    ) {
```

`FractionationPreset` の既存の `Hashable` extension（`Models.swift:114-117`）はそのままでよい。すでに `id` ベースで手書きされている。

- [ ] **Step 4: 呼び出し側を追従させる**

`app/PocketRT/Shared/AlphaBetaPicker.swift:16` の `Text(preset.label)` は `Text(LocalizedStringResource)` の初期化子に解決されるため**変更不要**。ビルドが通ることだけ確認する。

`app/PocketRT/Shared/PresetSheet.swift:19` の `Text(p.site)` も**変更不要**。

`app/PocketRT/Shared/PresetSheet.swift:30` の `Text(note)` も**変更不要**。

`app/PocketRT/Features/Reference/CitationListView.swift:11` の `Text(p.site)` も**変更不要**。

いずれもビルドエラーが出た場合のみ `Text(String(localized: <値>))` ではなく `Text(<値>)` のままで解決するか確認し、解決しない場合は報告する。**`String(localized:)` で包んで `Text(String)` にしてはならない。** それは非ローカライズのオーバーロードに戻す誤りであり、本計画が直そうとしている欠陥そのものである。

- [ ] **Step 5: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 114 tests in 20 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 6: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/Models.swift app/PocketRTTests/LocalizationModelTests.swift
git commit -m "refactor: プリセットの表示文字列を LocalizedStringResource にした

素の String は String Catalog に抽出されない。プリセット名 23 件、
プリセット注記 2 件、α/β ラベル 8 件、α/β 注記 4 件が対象。

LocalizedStringResource は Hashable に準拠しないため、AlphaBetaPreset の
合成 Hashable を id ベースの手書きに変えた（FractionationPreset と同じ形）。"
```

---

## Task 3: Citation.unsourcedNote を型変更する

**Files:**
- Modify: `app/PocketRT/Core/Citation.swift`
- Modify: `app/PocketRT/Features/Reference/CitationListView.swift:58`
- Modify: `app/PocketRTTests/LocalizationModelTests.swift`

**Interfaces:**
- Consumes: なし（Task 2 とは独立）
- Produces:
  - `Citation.unsourcedNote: LocalizedStringResource?`
  - `Citation.formattedReference: String` は戻り値の型を変えない

- [ ] **Step 1: 回帰テストを追加する**

`app/PocketRTTests/LocalizationModelTests.swift` の `LocalizationModelTests` struct の末尾（`alphaBetaEquatableByID` の後、閉じ括弧の前）に足す。

```swift
    @Test("出典未特定の citation は formattedReference に注記を返す")
    func unsourcedFormattedReference() {
        let c = Citation(id: "test", shortLabel: "テスト", unsourcedNote: "慣用レジメンです")
        #expect(c.hasPrimarySource == false)
        #expect(c.formattedReference == "慣用レジメンです")
    }

    @Test("一次文献がある citation は formattedReference に書誌を返す")
    func sourcedFormattedReference() {
        let c = Citation(id: "test", shortLabel: "テスト",
                         authors: "Nagata Y, et al.", journal: "Int J Radiat Oncol Biol Phys",
                         year: 2015, pmid: "26104943")
        #expect(c.hasPrimarySource == true)
        #expect(c.formattedReference == "Nagata Y, et al. Int J Radiat Oncol Biol Phys. 2015.")
    }

    @Test("出典未特定の注記は 6 件で、いずれも空でない")
    func unsourcedNotesAreNonEmpty() {
        let unsourced = Citations.all.filter { $0.unsourcedNote != nil }
        #expect(unsourced.count == 6)
        for c in unsourced {
            #expect(!String(localized: c.unsourcedNote!).isEmpty)
        }
    }
```

- [ ] **Step 2: テストが失敗することを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|TEST FAILED" | head -5
```

Expected: `String(localized: c.unsourcedNote!)` が `String` に適用できずコンパイルエラーになる

- [ ] **Step 3: Citation.swift の型を変える**

`unsourcedNote` の宣言（17 行目）と `init` の引数（29 行目）の型を変える。

```swift
    let unsourcedNote: LocalizedStringResource?
```

```swift
        unsourcedNote: LocalizedStringResource? = nil
```

`formattedReference`（47-50 行目）を次に置き換える。戻り値の型は `String` のままにする。書誌の連結に使うため。

```swift
    /// "Nagata Y, et al. Int J Radiat Oncol Biol Phys. 2015." 形式
    var formattedReference: String {
        guard hasPrimarySource else {
            return unsourcedNote.map { String(localized: $0) } ?? ""
        }
        return "\(authors) \(journal). \(year)."
    }
```

`Citation` の宣言から `Hashable` を外し、extension で `id` ベースの実装を与える。`Sendable` は残す（`LocalizedStringResource` は `Sendable` である）。

```swift
struct Citation: Identifiable, Sendable {
```

ファイル末尾（`url` プロパティを閉じる `}` の後、struct を閉じる `}` の外）に足す。

```swift
// LocalizedStringResource は Hashable に準拠しないため、合成できない。
// id は文献ごとに一意なので、これで同一性を決められる。
extension Citation: Hashable {
    static func == (lhs: Citation, rhs: Citation) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
```

- [ ] **Step 4: 呼び出し側を追従させる**

`app/PocketRT/Features/Reference/CitationListView.swift:58` の `Text(citation.unsourcedNote ?? "")` は、`??` の右辺の文字列リテラルが `LocalizedStringResource` に推論されるためそのままビルドが通る。通らない場合は次に書き換える。

```swift
                if let note = citation.unsourcedNote {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
```

**`String(localized:)` で包んで `Text(String)` にしてはならない。**

- [ ] **Step 5: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 117 tests in 20 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 6: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/Citation.swift app/PocketRT/Features/Reference/CitationListView.swift app/PocketRTTests/LocalizationModelTests.swift
git commit -m "refactor: 出典未特定の注記を LocalizedStringResource にした

対象は 6 件。formattedReference の戻り値は String のままにして、
注記を返す分岐だけ String(localized:) で解決する。

Citation の合成 Hashable を id ベースの手書きに変えた。"
```

---

## Task 4: ReferenceSection の解説文を型変更する

解説 8 セクションの `title` と `body` を対象にする。アプリで最も長く、臨床的に最も重い文章である。

**Files:**
- Modify: `app/PocketRT/Features/Reference/ReferenceContent.swift`
- Modify: `app/PocketRT/Features/Reference/ReferenceView.swift:7`
- Modify: `app/PocketRTTests/LocalizationModelTests.swift`

**Interfaces:**
- Consumes: なし（Task 2, 3 とは独立）
- Produces:
  - `ReferenceSection.title: LocalizedStringResource`
  - `ReferenceSection.body: LocalizedStringResource`
  - `ReferenceSection.id: String` と `.formula: String?` は変えない

- [ ] **Step 1: 回帰テストを追加する**

`app/PocketRTTests/LocalizationModelTests.swift` の struct 末尾に足す。

```swift
    @Test("解説は 8 セクションで、id は一意")
    func referenceSectionCount() {
        #expect(ReferenceContent.sections.count == 8)
        let ids = ReferenceContent.sections.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("解説の見出しと本文は空でない")
    func referenceSectionTextIsNonEmpty() {
        for s in ReferenceContent.sections {
            #expect(!String(localized: s.title).isEmpty, "見出しが空: \(s.id)")
            #expect(!String(localized: s.body).isEmpty, "本文が空: \(s.id)")
        }
    }

    @Test("扱わないこと章は治療期間の補正を実装していない旨を含む")
    func limitsSectionMentionsOTT() {
        let s = ReferenceContent.sections.first { $0.id == "limits" }
        #expect(s != nil)
        let body = s.map { String(localized: $0.body) } ?? ""
        #expect(body.contains("治療期間（OTT）の延長に対する生物学的補正は実装していません"))
    }
```

- [ ] **Step 2: テストが失敗することを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|TEST FAILED" | head -5
```

Expected: `String(localized: s.title)` が `String` に適用できずコンパイルエラーになる

- [ ] **Step 3: ReferenceSection の型を変える**

`app/PocketRT/Features/Reference/ReferenceContent.swift` の 1-9 行目を次に置き換える。`import Foundation` を `import SwiftUI` に変える必要はない。`LocalizedStringResource` は Foundation にある。

```swift
import Foundation

/// 解説 1 セクション。
///
/// `title` と `body` は `LocalizedStringResource` で保持する。
/// 素の `String` だと String Catalog に抽出されない。
/// `id` は言語非依存の安定キー、`formula` は数式なのでいずれも `String` のまま。
struct ReferenceSection: Identifiable {
    let id: String
    let title: LocalizedStringResource
    /// 数式（等幅で表示する）
    let formula: String?
    let body: LocalizedStringResource
}
```

8 セクションのデータは**一切変更しない**。複数行文字列リテラル（`"""`）はそのまま `LocalizedStringResource` に推論される。

- [ ] **Step 4: ReferenceView の Section 見出しを追従させる**

`Section(_:)` は `LocalizedStringKey` または `StringProtocol` を取り、`LocalizedStringResource` を受ける初期化子がない。`header:` を使う形に書き換える。`app/PocketRT/Features/Reference/ReferenceView.swift` の 6-25 行目を次に置き換える。

```swift
            ForEach(ReferenceContent.sections) { section in
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        if let formula = section.formula {
                            Text(formula)
                                .font(.callout.monospaced())
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color(.secondarySystemBackground))
                                )
                        }
                        Text(section.body)
                            .font(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text(section.title)
                }
            }
```

`Text(section.body)`（19 行目相当）は `Text(LocalizedStringResource)` に解決されるため変更不要。

もし `Section(section.title)` がそのままビルドを通る場合は、この書き換えを行わず元の形を残してよい。その場合は報告に記す。

- [ ] **Step 5: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 120 tests in 20 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 6: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Features/Reference/ReferenceContent.swift app/PocketRT/Features/Reference/ReferenceView.swift app/PocketRTTests/LocalizationModelTests.swift
git commit -m "refactor: 解説セクションの見出しと本文を LocalizedStringResource にした

8 セクションの title と body が対象。アプリで最も長い文章でありながら、
素の String だったため String Catalog に一度も載っていなかった。

Section(_:) は LocalizedStringResource を受ける初期化子を持たないため、
header: を使う形に書き換えた。文言は変更していない。"
```

---

## Task 5: カタログを再同期して同期検査が機能することを確かめる

**Files:**
- Modify: `app/PocketRT/Localizable.xcstrings`（スクリプトが書き換える）

**Interfaces:**
- Consumes: Task 1 の `app/tools/sync-strings.sh`、Task 2-4 の型変更
- Produces: なし

- [ ] **Step 1: 再同期する**

```bash
cd app
./tools/sync-strings.sh
```

Expected: 最終行の件数が 143 より大きい（モデル層 59 件が加わる）

- [ ] **Step 2: モデル層の文字列が載ったことを確かめる**

```bash
cd app
python3 -c "
import json
ks = set(json.load(open('PocketRT/Localizable.xcstrings'))['strings'])
probes = [
    ('プリセット名', '頭頸部根治'),
    ('プリセット注記', 'アイソセンタ処方'),
    ('α/β ラベル', '腫瘍（一般）'),
    ('α/β 注記', 'デフォルト'),
    ('解説の見出し', 'BED（生物学的等価線量）'),
]
for name, k in probes:
    print(('✅ 載った   ' if k in ks else '❌ 載っていない'), f'{name}: {k}')
body = [k for k in ks if k.startswith('n は分割回数')]
print(('✅ 載った   ' if body else '❌ 載っていない'), '解説の本文: BED セクション')
print('合計:', len(ks), '件')
"
```

Expected: 6 行すべて ✅

- [ ] **Step 3: 型変更のコミットとは分けてコミットする**

カタログの差分は 200 件近い JSON になる。型変更の差分と混ざるとレビューできない。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Localizable.xcstrings
git commit -m "chore: 型変更を反映して String Catalog を再同期した

モデル層の 59 件（プリセット名 23、プリセット注記 2、α/β ラベル 8、
α/β 注記 4、出典注記 6、解説の見出し 8、解説の本文 8）が新たに載った。"
```

- [ ] **Step 4: 同期漏れを検出できることを確かめる**

CI に入れる検査が実際に働くことを、現実に起きる筋書きで確かめる。「新しい UI 文字列を足したが同期を忘れた」状態を作る。

作業ツリーが clean であることを先に確認する。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git status --short
```

Expected: 出力なし

同期を伴わずに文字列を1つ足す。

```bash
cd app
python3 - <<'EOF'
import io
p = 'PocketRT/Features/Reference/ReferenceView.swift'
s = io.open(p, encoding='utf-8').read()
s = s.replace('.navigationBarTitleDisplayMode(.inline)',
              '.navigationBarTitleDisplayMode(.inline)\n        .accessibilityLabel("ZZ同期検査用の一時文字列")', 1)
io.open(p, 'w', encoding='utf-8').write(s)
EOF
./tools/sync-strings.sh > /dev/null
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
if git diff --exit-code -- app/PocketRT/Localizable.xcstrings > /dev/null; then
  echo "❌ 検査が機能しない（カタログに差分が出なかった）"
else
  echo "✅ 検査が機能する（同期漏れを差分として検出できる）"
fi
```

Expected: `✅ 検査が機能する（同期漏れを差分として検出できる）`

❌ が出た場合は CI 検査が無意味なので、原因を報告して止まる。

- [ ] **Step 5: 一時的な変更を戻す**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git checkout app/PocketRT/Features/Reference/ReferenceView.swift app/PocketRT/Localizable.xcstrings
git status --short
```

Expected: 出力なし。`ZZ同期検査用の一時文字列` がどこにも残っていないことを次で確かめる。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
grep -rn "ZZ同期検査用" app/ && echo "❌ 一時文字列が残っている" || echo "✅ 残っていない"
```

Expected: `✅ 残っていない`

---

## Task 6: 手順書と CHANGELOG を更新する

**Files:**
- Modify: `app/docs/manual-tests.md`
- Modify: `app/CHANGELOG.md`

**Interfaces:**
- Consumes: Task 1-5 の成果
- Produces: なし

- [ ] **Step 1: manual-tests.md にカタログ同期の手順を足す**

`app/docs/manual-tests.md` の §5.5（ローカライズ取りこぼしの機械的検査）の直後に次の節を足す。既存の grep 検査は消さない。役割が違う。

```markdown
### 5.6 String Catalog の同期

UI に見える文字列を追加または変更したら、必ず同期する。

```bash
cd app
./tools/sync-strings.sh
git add PocketRT/Localizable.xcstrings
```

`xcodebuild` は `.stringsdata` を生成するだけでカタログを更新しない。カタログへの反映は Xcode.app か `xcstringstool sync` の役割であり、このスクリプトが後者を包んでいる。

【退行監視】この手順がなかった時期（2026-08-06 以前）、`SWIFT_EMIT_LOC_STRINGS` が無効だったためカタログは 53 件で凍結し、文章監査で直した文言が旧版のまま残っていた。CI が同期の鮮度を検査するので、同期を忘れるとビルドが落ちる。

§5.5 の grep 検査とは役割が異なる。grep は `Text(変数)` が非ローカライズのオーバーロードに解決される誤りを捕まえ、本節はカタログがコードより古い状態を捕まえる。両方が要る。
```

- [ ] **Step 2: CHANGELOG に記録する**

`app/CHANGELOG.md` の「## 未リリース」の「### 修正」の先頭に足す。

```markdown
- 文字列抽出がビルドで動いていなかった。`SWIFT_EMIT_LOC_STRINGS` の既定は `NO` で、無効のままでは `Text("リテラル")` すら String Catalog に入らない。カタログは文章監査より前の 53 件で凍結していた。抽出を有効にし、`tools/sync-strings.sh` で同期できるようにしたうえで、CI が鮮度を検査するようにした
- 解説の見出しと本文、プリセット名、α/β ラベル、出典注記が素の `String` で保持されており、String Catalog に載っていなかった。`LocalizedStringResource` に変えた。表示は変わらない
```

- [ ] **Step 3: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/docs/manual-tests.md app/CHANGELOG.md
git commit -m "docs: String Catalog の同期手順と CHANGELOG を更新した"
```

- [ ] **Step 4: 全テストとビルドの最終確認**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 120 tests in 20 suites passed` と `** TEST SUCCEEDED **`

---

## 付録 A: コントローラが実施する仕上げ

以下は実装タスクではない。`main` へマージした後、コントローラが行う。

### A1: シミュレータで表示が変わっていないことを確かめる

本計画は日本語の文言を一切変更していないため、表示は変わらないはずである。型変更が描画に影響していないことだけを確かめる。

```bash
cd app
xcodebuild build -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO
xcrun simctl boot "iPhone 17" 2>/dev/null || true
xcrun simctl install booted "$(xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
  -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILT_PRODUCTS_DIR/{print $2}')/PocketRT.app"
xcrun simctl launch booted jp.yoshiki.PocketRT
```

確認する画面は、型変更が効く4箇所に絞る。

| 画面 | 見るもの |
|---|---|
| 計算タブのプリセットシート | プリセット名 23 件と注記が日本語で出る |
| 計算タブの α/β メニュー | ラベル 8 件と注記が日本語で出る |
| 情報画面の「計算式と α/β」 | 解説 8 セクションの見出しと本文が日本語で出る。見出しがセクションヘッダとして正しい位置にある |
| 情報画面の「プリセットの出典」 | 出典未特定 6 件の注記がオレンジで出る |

`header:` への書き換えでセクション見出しの見た目が変わっていないかを特に見る。

### A2: 公開リポジトリへ同期する

同期対象に `tools/sync-strings.sh` を加える。CI がこれを実行するため必須である。

```
PocketRT/  PocketRTTests/  project.yml  tools/  docs/data-sources.md  CHANGELOG.md
```

`project.yml` の `DEVELOPMENT_TEAM` を空にし、`grep -rn ""` で Team ID の混入がないことを確かめる。

### A3: CI に鮮度検査を追加する

公開リポジトリの `.github/workflows/ci.yml` で、`Verify test result` ステップの後、`Upload log on failure` の前に挿入する。

```yaml
      # カタログがコードより古いままコミットされることを防ぐ。
      # xcodebuild は .stringsdata を生成するだけでカタログを更新しないため、
      # 同期は tools/sync-strings.sh が担う。差分が出たら同期漏れである。
      - name: Verify String Catalog is in sync
        run: |
          set -euo pipefail
          ./tools/sync-strings.sh
          if ! git diff --exit-code -- PocketRT/Localizable.xcstrings; then
            echo "::error::String Catalog がコードより古いです。app/ で ./tools/sync-strings.sh を実行してコミットしてください"
            exit 1
          fi
          echo "String Catalog は同期されています"
```

公開リポジトリのルートがアプリのルートなので、`working-directory` の指定は要らない。

CI が初回に失敗した場合は、まずランナーの Xcode バージョンを確認する。`xcstringstool sync` の挙動がバージョンに依存する可能性がある（spec §7）。

---

## 完了の定義

- [ ] `SWIFT_EMIT_LOC_STRINGS` が `YES` で、`.stringsdata` が生成される
- [ ] `app/tools/sync-strings.sh` が引数なしで動き、カタログを更新する
- [ ] カタログにモデル層の 59 件が載っている
- [ ] 文章監査より前の旧文言がカタログから消えている
- [ ] テストが全通過する（120 件 / 20 スイート）
- [ ] `en` はカタログに存在しない
- [ ] アプリの表示が変わっていない（付録 A1）
- [ ] 同期漏れがカタログの差分として検出できる（Task 5 Step 4）
- [ ] 公開リポジトリの CI に鮮度検査が入り、グリーンである（付録 A3）
- [ ] `manual-tests.md` に同期手順がある
