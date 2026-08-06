# PocketRT 自施設プリセット（D1）実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 施設ごとの線量分割プロトコルを利用者が登録し、内蔵プリセットと区別された形で使えるようにする。あわせて出典の状態を 3 段階で表せるようにする。

**Architecture:** 内蔵プリセットに言語非依存の安定キーを与えて非表示状態を保存できるようにし、自施設プリセットは出典を持ちえない別の型として定義する。両者は `PresetSelection` に包んで単一の適用経路を通す。永続化は URL を注入できる store で行い、テストで実ファイルを触らない。

**Tech Stack:** Swift 6 / SwiftUI / iOS 18+ / Swift Testing / xcodegen

**Spec:** `app/docs/superpowers/specs/2026-08-06-pocketrt-institutional-presets-design.md`

## Global Constraints

- 作業ディレクトリは `app/`。`project.yml` が真であり `.xcodeproj` は `xcodegen generate` の生成物。手で編集しない
- **内蔵プリセットの値（線量・分割数・α/β・出典）を変更しない。** 本計画は内蔵の中身に手を触れない。触れてよいのは `id` の付与だけ
- **`en` はカタログに追加しない。** 表示は日本語のまま
- UI に見える文字列を追加したら `./tools/sync-strings.sh` を実行してカタログをコミットする。CI が鮮度を検査する
- 素の `String` パラメータに日本語リテラルを渡さない。View の部品パラメータは `LocalizedStringKey`、モデルのデータは `LocalizedStringResource`。ただし**利用者が入力した値（`InstitutionalPreset.name` / `.note`）は実行時データなので `String`**
- `LocalizedStringResource` は `Hashable` に準拠しない。保持する struct は `id` ベースの `==` と `hash(into:)` を手書きする
- `Section(_ titleResource: LocalizedStringResource)` は Xcode 26 の SDK にしかない。CI は Xcode 16.4 で動く。`Section { } header: { Text(...) }` の形を使う
- 数値の検証は `Double(_:)` の結果が `isFinite` であることを確認する。`Double("inf")` と `Double("1e309")` は `+∞` を返し `> 0` を通過する
- テストは Swift Testing（`@Suite` / `@Test` / `#expect`）。既存 120 件を壊さない
- `git add -A` を使わない。明示パスを指定する
- コミットメッセージは日本語

---

## ファイル構成

| ファイル | 責務 | 変更 |
|---|---|---|
| `Core/Models.swift` | `FractionationPreset` の定義 | `id` を `String` に |
| `Core/Presets.swift` | 内蔵 18 件のデータ | 安定キーを付与 |
| `Core/InstitutionalPreset.swift` | 自施設プリセットの型 | 新規 |
| `Core/InstitutionalPresetStore.swift` | JSON への永続化 | 新規 |
| `Core/PresetSelection.swift` | 内蔵と自施設を包む適用単位 | 新規 |
| `Core/Citation.swift` | 出典の型 | `guidelineNote` と `SourceKind` |
| `Core/Citations.swift` | 出典のデータ | 5 件を `guideline` に、`conventionalRegimen` を削除 |
| `Features/Preset/PresetStoreModel.swift` | 自施設プリセットの保持と検証 | 新規 |
| `Features/Preset/PresetEditorView.swift` | 編集画面 | 新規 |
| `Shared/PresetSheet.swift` | 選択シート | 自施設節と編集導線 |
| `Features/Reference/CitationListView.swift` | 出典一覧 | 3 段階表示と自施設節 |
| 3 つの ViewModel | 適用処理 | `PresetSelection` を受ける |

---

## Task 1: 内蔵プリセットに安定キーを与える

`FractionationPreset.id` は現在 `UUID()` の既定値で、`static let all` の初期化時に決まるため**プロセスごとに変わる**。非表示状態を保存するには安定キーが要る。

**Files:**
- Modify: `app/PocketRT/Core/Models.swift`
- Modify: `app/PocketRT/Core/Presets.swift`
- Create: `app/PocketRTTests/PresetKeyTests.swift`

**Interfaces:**
- Produces: `FractionationPreset.id: String`。内蔵は `"conventional_head_neck"` 等の安定キー

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/PresetKeyTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("内蔵プリセットの安定キー")
struct PresetKeyTests {

    @Test("すべてのプリセットが id を持ち、一意である")
    func idsAreUniqueAndNonEmpty() {
        let ids = FractionationPresets.all.map(\.id)
        #expect(ids.count == 18)
        #expect(!ids.contains(where: \.isEmpty))
        #expect(Set(ids).count == ids.count)
    }

    @Test("id は英小文字・数字・アンダースコアのみ")
    func idsUseStableCharacters() {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789_")
        for p in FractionationPresets.all {
            #expect(p.id.unicodeScalars.allSatisfy { allowed.contains($0) }, "不正な id: \(p.id)")
        }
    }

    @Test("id は静的に決まっており、配列を作り直しても変わらない")
    func idsAreStableAcrossInstances() {
        let first = FractionationPresets.all.map(\.id)
        let again = FractionationPresets.all.map(\.id)
        #expect(first == again)
        // 同じ値で作り直しても id が変わらないことを、既知のキーで確かめる
        #expect(FractionationPresets.all.contains { $0.id == "conventional_head_neck" })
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

Expected: `id` が `UUID` のためコンパイルエラー、または `conventional_head_neck` が見つからず失敗する

- [ ] **Step 3: `FractionationPreset.id` を `String` にする**

`app/PocketRT/Core/Models.swift` の `FractionationPreset` を変える。`id` の既定値をなくし、必須引数にする。

```swift
struct FractionationPreset: Identifiable {
    /// 言語非依存の安定キー。非表示設定の保存に使うため、
    /// UUID のように起動ごとに変わる値であってはならない。
    let id: String
    let category: PresetCategory
    let site: LocalizedStringResource
    let totalDose: Double
    let fractions: Int
    let recommendedAlphaBeta: Double
    let citations: [Citation]
    let note: LocalizedStringResource?

    init(
        id: String,
        category: PresetCategory,
        site: LocalizedStringResource,
        totalDose: Double,
        fractions: Int,
        recommendedAlphaBeta: Double,
        citations: [Citation],
        note: LocalizedStringResource? = nil
    ) {
        self.id = id
        self.category = category
        self.site = site
        self.totalDose = totalDose
        self.fractions = fractions
        self.recommendedAlphaBeta = recommendedAlphaBeta
        self.citations = citations
        self.note = note
    }
```

`regimenLabel` と `Hashable` の extension はそのまま残す。`Hashable` はすでに `id` ベースで手書きされている。

- [ ] **Step 4: 18 件にキーを付ける**

`app/PocketRT/Core/Presets.swift` の各行に `id:` を先頭引数として足す。**線量・分割数・α/β・出典・note は 1 文字も変えない。**

```swift
        // 通常分割
        FractionationPreset(id: "conventional_head_neck", category: .conventional, site: "頭頸部根治",   totalDose: 70.0, fractions: 35, recommendedAlphaBeta: 10,  citations: [Citations.nccnHeadNeck]),
        FractionationPreset(id: "conventional_prostate", category: .conventional, site: "前立腺癌根治", totalDose: 78.0, fractions: 39, recommendedAlphaBeta: 1.5, citations: [Citations.jastroProstate]),
        FractionationPreset(id: "conventional_esophagus", category: .conventional, site: "食道癌根治",   totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10,  citations: [Citations.jcog0303, Citations.jcog0909]),
        FractionationPreset(id: "conventional_breast", category: .conventional, site: "乳癌温存術後", totalDose: 50.0, fractions: 25, recommendedAlphaBeta: 4,   citations: [Citations.breastConventional]),
        FractionationPreset(id: "conventional_glioblastoma", category: .conventional, site: "Glioblastoma", totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10, citations: [Citations.stupp]),

        // 中等度寡分割
        FractionationPreset(id: "hypo_prostate_moderate", category: .hypofractionation, site: "前立腺癌中等度寡分割",   totalDose: 60.0,  fractions: 20, recommendedAlphaBeta: 1.5, citations: [Citations.chhip]),
        FractionationPreset(id: "hypo_breast_start_b", category: .hypofractionation, site: "乳癌寡分割 (START-B)",  totalDose: 40.05, fractions: 15, recommendedAlphaBeta: 4,   citations: [Citations.startB]),
        FractionationPreset(id: "hypo_breast_whelan", category: .hypofractionation, site: "乳癌寡分割 (Whelan)",   totalDose: 42.56, fractions: 16, recommendedAlphaBeta: 4,   citations: [Citations.whelan]),
        FractionationPreset(id: "hypo_breast_fast_forward", category: .hypofractionation, site: "乳癌超寡分割 (FAST-F)", totalDose: 26.0,  fractions: 5,  recommendedAlphaBeta: 4,   citations: [Citations.fastForward]),

        // SRT（頭蓋内）
        FractionationPreset(id: "srt_brain_mets_srs_standard", category: .srt, site: "脳転移 SRS 単発・標準",   totalDose: 20.0, fractions: 1, recommendedAlphaBeta: 10, citations: [Citations.rtog9005]),
        FractionationPreset(id: "srt_brain_mets_srs_high", category: .srt, site: "脳転移 SRS 単発・高線量", totalDose: 24.0, fractions: 1, recommendedAlphaBeta: 10, citations: [Citations.rtog9005]),
        FractionationPreset(id: "srt_acoustic_neuroma", category: .srt, site: "聴神経腫瘍",             totalDose: 12.0, fractions: 1, recommendedAlphaBeta: 2,  citations: [Citations.conventionalRegimen]),

        // SBRT（体幹部）
        FractionationPreset(id: "sbrt_lung_peripheral", category: .sbrt, site: "早期肺癌 末梢", totalDose: 48.0,  fractions: 4, recommendedAlphaBeta: 10,  citations: [Citations.jcog0403],
                            note: "アイソセンタ処方"),
        FractionationPreset(id: "sbrt_lung_central", category: .sbrt, site: "早期肺癌 中心", totalDose: 60.0,  fractions: 8, recommendedAlphaBeta: 10,  citations: [Citations.jrosg10_1],
                            note: "アイソセンタ処方。JROSG10-1 の推奨線量"),

        // 緩和
        FractionationPreset(id: "palliative_bone_single", category: .palliative, site: "骨転移", totalDose:  8.0, fractions:  1, recommendedAlphaBeta: 10, citations: [Citations.bonePainTrial]),
        FractionationPreset(id: "palliative_bone_5fx", category: .palliative, site: "骨転移", totalDose: 20.0, fractions:  5, recommendedAlphaBeta: 10, citations: [Citations.boneMetsMeta]),
        FractionationPreset(id: "palliative_bone_10fx", category: .palliative, site: "骨転移",   totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citations: [Citations.boneMetsMeta]),
        FractionationPreset(id: "palliative_whole_brain", category: .palliative, site: "全脳照射",       totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citations: [Citations.conventionalRegimen])
```

- [ ] **Step 5: 値が変わっていないことを機械的に確かめる**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git diff -- app/PocketRT/Core/Presets.swift | grep '^[+-]' | grep -v '^[+-][+-]' \
  | grep -oE 'totalDose: [0-9.]+|fractions: [0-9]+|recommendedAlphaBeta: [0-9.]+' | sort | uniq -c | sort -rn | head -20
```

Expected: 追加行と削除行で同じ値が同じ回数現れる（`id:` を足しただけなので、数値は一対一で対応する）

- [ ] **Step 6: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 123 tests in 21 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 7: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/Models.swift app/PocketRT/Core/Presets.swift app/PocketRTTests/PresetKeyTests.swift app/PocketRT.xcodeproj/project.pbxproj
git commit -m "refactor: 内蔵プリセットに言語非依存の安定キーを与えた

id は UUID() の既定値で static let all の初期化時に決まるため、
プロセスごとに変わっていた。内蔵プリセットの非表示状態を保存するには
再起動をまたいで同じキーで参照できる必要がある。

Citation がすでに id: String を採っており、その先例に倣った。
線量・分割数・α/β・出典は変更していない。"
```

新規テストファイルの登録で `xcodegen generate` が必要になる。`project.pbxproj` に差分が出たら同じコミットに含める。

---

## Task 2: 出典を 3 段階にする

**Files:**
- Modify: `app/PocketRT/Core/Citation.swift`
- Modify: `app/PocketRT/Core/Citations.swift`
- Modify: `app/PocketRT/Core/Presets.swift`
- Modify: `app/PocketRT/Features/Reference/CitationListView.swift`
- Create: `app/PocketRTTests/SourceKindTests.swift`

**Interfaces:**
- Consumes: Task 1 の `FractionationPreset.id`
- Produces: `Citation.kind: SourceKind`、`Citation.guidelineNote: LocalizedStringResource?`

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/SourceKindTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("出典の 3 段階")
struct SourceKindTests {

    @Test("pmid があれば primary")
    func primaryByPMID() {
        let c = Citation(id: "t", shortLabel: "T", pmid: "12345")
        #expect(c.kind == .primary)
    }

    @Test("guidelineNote だけなら guideline")
    func guidelineKind() {
        let c = Citation(id: "t", shortLabel: "T", guidelineNote: "ガイドラインの記載")
        #expect(c.kind == .guideline)
        #expect(c.hasPrimarySource == false)
    }

    @Test("どちらもなければ unsourced")
    func unsourcedKind() {
        let c = Citation(id: "t", shortLabel: "T", unsourcedNote: "根拠不明")
        #expect(c.kind == .unsourced)
    }

    @Test("ガイドライン由来の 5 件が guideline になっている")
    func guidelineCitationsAreClassified() {
        let expected = ["jastro_head_neck", "jastro_prostate", "jastro_breast",
                        "jastro_whole_brain", "jastro_acoustic"]
        for id in expected {
            let c = Citations.byID(id)
            #expect(c != nil, "見つからない: \(id)")
            #expect(c?.kind == .guideline, "guideline でない: \(id)")
        }
    }

    @Test("慣用レジメンの Citation は残っていない")
    func conventionalRegimenRemoved() {
        #expect(Citations.byID("conventional_regimen") == nil)
        #expect(!FractionationPresets.all.contains { $0.citations.contains { $0.id == "conventional_regimen" } })
    }

    @Test("Citations.all が定義済みの全件を列挙している")
    func allListsEveryCitation() {
        // プリセットが参照する出典はすべて all に含まれる
        for p in FractionationPresets.all {
            for c in p.citations {
                #expect(Citations.byID(c.id) != nil, "all に未登録: \(c.id)")
            }
        }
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

Expected: `guidelineNote` と `kind` が存在せずコンパイルエラー

- [ ] **Step 3: `Citation` に `guidelineNote` と `SourceKind` を足す**

`app/PocketRT/Core/Citation.swift` を変える。

```swift
/// 出典の状態。
///
/// ガイドラインは追跡可能な出典であり、版と章を書けば読者が確かめられる。
/// 根拠を同定できていない状態とは区別する。
enum SourceKind: Sendable {
    case primary      // pmid または doi がある
    case guideline    // ガイドラインに明記されている
    case unsourced    // 根拠を同定できていない
}
```

`Citation` の格納プロパティに 1 つ足し、`init` にも引数を足す。位置は `unsourcedNote` の直前とする。

```swift
    let guidelineNote: LocalizedStringResource?
    let unsourcedNote: LocalizedStringResource?
```

```swift
        guidelineNote: LocalizedStringResource? = nil,
        unsourcedNote: LocalizedStringResource? = nil
```

```swift
        self.guidelineNote = guidelineNote
```

計算プロパティを足す。`hasPrimarySource` は既存の呼び出し元（`CitationListView.swift:41` と `LocalizationModelTests`）があるため残す。

```swift
    /// 出典の状態
    var kind: SourceKind {
        if pmid != nil || doi != nil { return .primary }
        if guidelineNote != nil { return .guideline }
        return .unsourced
    }
```

- [ ] **Step 4: 5 件の出典をガイドライン由来に差し替える**

`app/PocketRT/Core/Citations.swift` を変える。`nccnHeadNeck` を `jastroHeadNeck`、`breastConventional` を `jastroBreast` に改名し、`jastroWholeBrain` と `jastroAcoustic` を新設する。

```swift
    static let jastroHeadNeck = Citation(
        id: "jastro_head_neck", shortLabel: "JASTRO 計画GL 2020 頭頸部",
        guidelineNote: "放射線治療計画ガイドライン 2020 年版 頭頸部「70 Gy/35 回/7 週の通常分割照射が標準分割照射法である」")

    static let jastroProstate = Citation(
        id: "jastro_prostate", shortLabel: "JASTRO 計画GL 2020 泌尿器",
        guidelineNote: "放射線治療計画ガイドライン 2020 年版 泌尿器「IMRT の場合には 74〜78 Gy が用いられることが多い」。分割数は同記載からは確認できない（1 回 2 Gy とすれば 39 回）")

    static let jastroBreast = Citation(
        id: "jastro_breast", shortLabel: "JASTRO 計画GL 2020 胸部",
        guidelineNote: "放射線治療計画ガイドライン 2020 年版 胸部「通常分割照射（50 Gy/25 回/35 日）」")

    static let jastroWholeBrain = Citation(
        id: "jastro_whole_brain", shortLabel: "JASTRO 計画GL 2020 緩和",
        guidelineNote: "放射線治療計画ガイドライン 2020 年版 緩和「全脳照射では、30 Gy/10 回/2 週が標準的である」")

    static let jastroAcoustic = Citation(
        id: "jastro_acoustic", shortLabel: "JASTRO 計画GL 2020 中枢神経",
        guidelineNote: "放射線治療計画ガイドライン 2020 年版 中枢神経「SRS：辺縁線量 12〜13 Gy で行われることが多く」")
```

`conventionalRegimen` の定義を削除する。`all` の配列を更新する。

```swift
    static let all: [Citation] = [
        chhip, startB, fastForward, whelan, jcog0403, jrosg10_1, jcog0303, jcog0909, rtog9005, boneMetsMeta,
        jastroHeadNeck, jastroProstate, jastroBreast, jastroWholeBrain, jastroAcoustic,
        stupp, bonePainTrial
    ]
```

`app/PocketRT/Core/Presets.swift` の参照を差し替える。

| プリセット | 変更前 | 変更後 |
|---|---|---|
| `conventional_head_neck` | `Citations.nccnHeadNeck` | `Citations.jastroHeadNeck` |
| `conventional_breast` | `Citations.breastConventional` | `Citations.jastroBreast` |
| `srt_acoustic_neuroma` | `Citations.conventionalRegimen` | `Citations.jastroAcoustic` |
| `palliative_whole_brain` | `Citations.conventionalRegimen` | `Citations.jastroWholeBrain` |

`conventional_prostate` の `Citations.jastroProstate` は id が同じなので参照の変更は不要。

**あわせて、PubMed で確定済みの 2 件を反映する。** 照合結果は `data-sources.md` §B4.1 に記録済みだが、コードには反映されておらず、アプリは今も「原著の書誌情報は未照合」と表示している。

```swift
    static let stupp = Citation(
        id: "stupp", shortLabel: "Stupp レジメン",
        authors: "Stupp R, Mason WP, van den Bent MJ, et al.",
        title: "Radiotherapy plus concomitant and adjuvant temozolomide for glioblastoma.",
        journal: "N Engl J Med", year: 2005,
        pmid: "15758009", doi: "10.1056/NEJMoa043330")

    static let bonePainTrial = Citation(
        id: "bone_pain_trial", shortLabel: "Bone Pain Trial",
        authors: "Bone Pain Trial Working Party.",
        title: "8 Gy single fraction radiotherapy for the treatment of metastatic skeletal pain: randomised comparison with a multifraction schedule over 12 months of patient follow-up.",
        journal: "Radiother Oncol", year: 1999,
        pmid: "10577696")
```

Bone Pain Trial には DOI が付与されていない。`doi` は書かない。**推測で埋めない。**

- [ ] **Step 5: `CitationListView` を 3 段階表示にする**

`app/PocketRT/Features/Reference/CitationListView.swift` の `CitationRow` を書き換える。`hasPrimarySource` の分岐を `kind` に変える。

```swift
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(citation.shortLabel)
                .font(.caption.bold())
            switch citation.kind {
            case .primary:
                Text(citation.formattedReference)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    if let pmid = citation.pmid {
                        Text("PMID \(pmid)").font(.caption2).foregroundStyle(.tertiary)
                    }
                    if let url = citation.url {
                        Link("開く", destination: url).font(.caption2)
                    }
                }
            case .guideline:
                // ガイドラインは確かめられる出典なので、オレンジ（根拠不明の印）にしない
                if let note = citation.guidelineNote {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            case .unsourced:
                if let note = citation.unsourcedNote {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
    }
```

- [ ] **Step 6: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 129 tests in 22 suites passed` と `** TEST SUCCEEDED **`

`LocalizationModelTests` の「出典未特定の注記は 6 件で、いずれも空でない」というテストは失敗する。本タスクの後、**根拠不明の出典は 0 件になる**（4 件がガイドライン由来、2 件が一次文献、1 件が削除）。件数を 0 に書き換えると何も検証しないテストになるため、次に差し替える。

```swift
    @Test("すべての出典が一次文献かガイドラインに基づく")
    func everyCitationHasAKnownSource() {
        for c in Citations.all {
            #expect(c.kind != .unsourced, "根拠が同定できていない: \(c.shortLabel)")
        }
    }
```

この状態は本タスクの成果であり、将来プリセットを足すときに根拠なしのものが紛れ込めば失敗する。

- [ ] **Step 7: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/Citation.swift app/PocketRT/Core/Citations.swift app/PocketRT/Core/Presets.swift \
        app/PocketRT/Features/Reference/CitationListView.swift app/PocketRTTests/SourceKindTests.swift \
        app/PocketRTTests/LocalizationModelTests.swift app/PocketRT/Localizable.xcstrings app/PocketRT.xcodeproj/project.pbxproj
git commit -m "feat: 出典の状態を 3 段階（一次文献・ガイドライン・根拠不明）にした

ガイドライン照合の結果、出典未特定としていた 5 件が JASTRO 放射線治療
計画ガイドライン 2020 に明記されていることが確認された。ガイドラインは
版と章を書けば読者が確かめられる出典であり、根拠を同定できていない
状態と同じ扱いで表示するのは不正確である。

guideline はオレンジにしない。オレンジは根拠を確かめられていないことの
印である。

前立腺癌根治には、分割数がガイドラインの当該記載からは確認できない旨を
注記した。根拠の範囲を偽らないため。

あわせて、PubMed で確定済みだった 2 件（Stupp: PMID 15758009、
Bone Pain Trial: PMID 10577696）をコードに反映した。data-sources.md
には記録済みだったが、アプリは未照合と表示したままだった。

この結果、根拠が同定できていない出典は 0 件になった。"
```

---

## Task 3: 自施設プリセットの型と永続化

**Files:**
- Create: `app/PocketRT/Core/InstitutionalPreset.swift`
- Create: `app/PocketRT/Core/InstitutionalPresetStore.swift`
- Create: `app/PocketRTTests/InstitutionalPresetStoreTests.swift`

**Interfaces:**
- Produces:
  - `struct InstitutionalPreset: Identifiable, Codable, Sendable, Hashable`（`id: String`, `name: String`, `totalDose: Double`, `fractions: Int`, `alphaBeta: Double?`, `note: String?`, `createdAt: Date`, `regimenLabel: String`）
  - `struct InstitutionalPresetData: Codable, Sendable`（`schemaVersion: Int`, `presets: [InstitutionalPreset]`, `hiddenBuiltInKeys: [String]`）
  - `struct InstitutionalPresetStore`（`init(fileURL:)`, `load() throws -> InstitutionalPresetData`, `save(_:) throws`, `static let currentSchemaVersion = 1`）
  - `enum InstitutionalPresetStoreError: Error`（`.unsupportedSchemaVersion(Int)`）

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/InstitutionalPresetStoreTests.swift` を新規作成する。実ファイルを触らないよう、テストごとに一時ディレクトリを使う。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("自施設プリセットの永続化")
struct InstitutionalPresetStoreTests {

    /// テストごとに使い捨ての URL を返す
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-test-\(UUID().uuidString).json")
    }

    private func sample(name: String = "前立腺癌根治") -> InstitutionalPreset {
        InstitutionalPreset(id: UUID().uuidString, name: name, totalDose: 60.0,
                            fractions: 20, alphaBeta: 1.5, note: "IGRT 併用",
                            createdAt: Date(timeIntervalSince1970: 1_700_000_000))
    }

    @Test("保存と読み込みの往復で内容が一致する")
    func roundTrip() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let store = InstitutionalPresetStore(fileURL: url)
        let data = InstitutionalPresetData(
            schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
            presets: [sample()], hiddenBuiltInKeys: ["srt_acoustic_neuroma"])
        try store.save(data)
        let loaded = try store.load()
        #expect(loaded.presets == data.presets)
        #expect(loaded.hiddenBuiltInKeys == ["srt_acoustic_neuroma"])
    }

    @Test("ファイルがなければ空の内容を返す")
    func loadMissingFile() throws {
        let store = InstitutionalPresetStore(fileURL: tempURL())
        let loaded = try store.load()
        #expect(loaded.presets.isEmpty)
        #expect(loaded.hiddenBuiltInKeys.isEmpty)
    }

    @Test("壊れた JSON を読んでも落ちず、空の内容を返す")
    func loadCorruptedFile() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{ これは JSON ではない".utf8).write(to: url)
        let store = InstitutionalPresetStore(fileURL: url)
        let loaded = try store.load()
        #expect(loaded.presets.isEmpty)
    }

    @Test("未知の schemaVersion は読み込まずエラーを返す")
    func rejectsUnknownSchemaVersion() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"schemaVersion":99,"presets":[],"hiddenBuiltInKeys":[]}"#.utf8).write(to: url)
        let store = InstitutionalPresetStore(fileURL: url)
        #expect(throws: InstitutionalPresetStoreError.self) { try store.load() }
    }

    @Test("非表示キーが store を作り直しても保持される")
    func hiddenKeysSurviveNewStoreInstance() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try InstitutionalPresetStore(fileURL: url).save(
            InstitutionalPresetData(schemaVersion: 1, presets: [],
                                    hiddenBuiltInKeys: ["palliative_bone_single"]))
        // 別インスタンスで読み直す（アプリ再起動に相当）
        let loaded = try InstitutionalPresetStore(fileURL: url).load()
        #expect(loaded.hiddenBuiltInKeys == ["palliative_bone_single"])
    }

    @Test("regimenLabel は内蔵プリセットと同じ書式")
    func regimenLabelFormat() {
        #expect(sample().regimenLabel == "60 Gy / 20 Fr")
        let fractional = InstitutionalPreset(id: "x", name: "n", totalDose: 40.05,
                                            fractions: 15, alphaBeta: nil, note: nil,
                                            createdAt: Date(timeIntervalSince1970: 0))
        #expect(fractional.regimenLabel == "40.05 Gy / 15 Fr")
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

Expected: `InstitutionalPreset` が存在せずコンパイルエラー

- [ ] **Step 3: 型を作る**

`app/PocketRT/Core/InstitutionalPreset.swift` を新規作成する。

```swift
import Foundation

/// 利用者が登録した施設のプロトコル。
///
/// 内蔵プリセットとは別の型にしている。自施設プリセットは出典を持ちえず、
/// 型が違うことでそれが表れる。`name` と `note` は利用者の入力した
/// 実行時データなので `String` である（翻訳対象ではない）。
struct InstitutionalPreset: Identifiable, Codable, Sendable, Hashable {
    let id: String
    var name: String
    var totalDose: Double
    var fractions: Int
    /// nil のときは、選択しても α/β を変更しない。
    /// プロトコルが α/β を定めていないのに値を入れさせると、
    /// 存在しない臨床的判断をアプリが作り出すことになる。
    var alphaBeta: Double?
    var note: String?
    var createdAt: Date

    /// 表示用: "60 Gy / 20 Fr"。内蔵プリセットと同じ書式。
    var regimenLabel: String {
        let doseStr = totalDose == totalDose.rounded() ? "\(Int(totalDose))" : String(format: "%.2f", totalDose)
        return "\(doseStr) Gy / \(fractions) Fr"
    }
}

/// 保存されるデータ全体
struct InstitutionalPresetData: Codable, Sendable, Equatable {
    var schemaVersion: Int
    var presets: [InstitutionalPreset]
    /// 一覧から隠した内蔵プリセットの安定キー
    var hiddenBuiltInKeys: [String]

    static let empty = InstitutionalPresetData(
        schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
        presets: [], hiddenBuiltInKeys: [])
}
```

`regimenLabel` の書式は `FractionationPreset.regimenLabel`（`Models.swift`）と同じにする。`40.05` が `"40.05"` になるのは `%.2f` によるものである。

- [ ] **Step 4: store を作る**

`app/PocketRT/Core/InstitutionalPresetStore.swift` を新規作成する。

```swift
import Foundation

enum InstitutionalPresetStoreError: Error, Equatable {
    /// このバージョンのアプリが読めない形式
    case unsupportedSchemaVersion(Int)
}

/// 自施設プリセットを JSON ファイルに保存する。
///
/// 保存先の URL を注入できるようにしてある。テストで実際のアプリの
/// 保存先を触らずに検証するため。
struct InstitutionalPresetStore {
    static let currentSchemaVersion = 1

    let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// アプリが実際に使う保存先
    static func defaultURL() throws -> URL {
        let dir = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)
        return dir.appendingPathComponent("institutional-presets.json")
    }

    /// 読み込む。
    ///
    /// **ファイルがない場合だけ空を返す。** これは初回起動の正常な経路である。
    /// ファイルが存在して読めない場合は必ずエラーを投げる。空を返すと、
    /// 呼び出し側がそれを「未登録」と解釈して上書き保存し、利用者の登録が消える。
    /// 「未登録」と「壊れて消えた」は呼び出し側が区別できなければならない。
    func load() throws -> InstitutionalPresetData {
        guard let raw = try? Data(contentsOf: fileURL) else { return .empty }

        // schemaVersion だけ先に読む。全体のデコードに失敗しても、
        // 未知の形式であることは判別できるようにする。
        struct VersionProbe: Decodable { let schemaVersion: Int }
        if let probe = try? JSONDecoder().decode(VersionProbe.self, from: raw),
           probe.schemaVersion != Self.currentSchemaVersion {
            throw InstitutionalPresetStoreError.unsupportedSchemaVersion(probe.schemaVersion)
        }

        guard let decoded = try? JSONDecoder().decode(InstitutionalPresetData.self, from: raw) else {
            return .empty
        }
        return decoded
    }

    func save(_ data: InstitutionalPresetData) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: fileURL, options: .atomic)
    }
}
```

- [ ] **Step 5: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 135 tests in 23 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 6: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/InstitutionalPreset.swift app/PocketRT/Core/InstitutionalPresetStore.swift \
        app/PocketRTTests/InstitutionalPresetStoreTests.swift app/PocketRT.xcodeproj/project.pbxproj
git commit -m "feat: 自施設プリセットの型と永続化を追加した

内蔵とは別の型にした。自施設プリセットは出典を持ちえず、
型が違うことでそれが表れる。

保存先の URL を注入できるようにし、テストで実際の保存先を
触らずに検証できるようにした。既存の HolidayProvider や
時計の注入と同じ作りである。

壊れた JSON は空として扱うが、未知の schemaVersion はエラーにする。
将来の形式を空と誤認して上書きすると登録が消えるため。"
```

---

## Task 4: 適用経路を一本化する

内蔵と自施設で `apply` を二重に持つと、3 つの ViewModel で 6 メソッドになる。包む型を作って単一の経路にする。

**Files:**
- Create: `app/PocketRT/Core/PresetSelection.swift`
- Modify: `app/PocketRT/Features/SimpleCalc/SimpleCalcViewModel.swift`
- Modify: `app/PocketRT/Features/Schedule/ScheduleViewModel.swift`
- Modify: `app/PocketRT/Features/MultiCourse/MultiCourseViewModel.swift`
- Modify: `app/PocketRT/Features/SimpleCalc/SimpleCalcView.swift`
- Modify: `app/PocketRT/Features/Schedule/ScheduleView.swift`
- Modify: `app/PocketRT/Features/MultiCourse/MultiCourseView.swift`
- Create: `app/PocketRTTests/PresetSelectionTests.swift`

**Interfaces:**
- Consumes: Task 1 の `FractionationPreset.id`、Task 3 の `InstitutionalPreset`
- Produces:
  - `enum PresetSelection: Identifiable, Sendable`（`.builtIn(FractionationPreset)` / `.institutional(InstitutionalPreset)`）
  - `PresetSelection.totalDose: Double`、`.fractions: Int`、`.alphaBeta: Double?`
  - 各 ViewModel の `apply(_ selection: PresetSelection)`
  - `SimpleCalcViewModel.activeInstitutionalName: String?`、`ScheduleViewModel.activeInstitutionalName: String?`

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/PresetSelectionTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("プリセットの適用")
struct PresetSelectionTests {

    private func institutional(alphaBeta: Double?) -> InstitutionalPreset {
        InstitutionalPreset(id: "i1", name: "自施設 前立腺", totalDose: 60.0,
                            fractions: 20, alphaBeta: alphaBeta, note: nil,
                            createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("内蔵プリセットを適用すると線量・分割数・α/β が入る")
    func applyBuiltIn() {
        let vm = SimpleCalcViewModel()
        let p = FractionationPresets.all.first { $0.id == "hypo_prostate_moderate" }!
        vm.apply(.builtIn(p))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "1.5")
    }

    @Test("α/β を持つ自施設プリセットは α/β も入る")
    func applyInstitutionalWithAlphaBeta() {
        let vm = SimpleCalcViewModel()
        vm.alphaBetaText = "10"
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "1.5")
    }

    @Test("α/β を持たない自施設プリセットは α/β を変えない")
    func applyInstitutionalWithoutAlphaBeta() {
        let vm = SimpleCalcViewModel()
        vm.alphaBetaText = "10"
        vm.apply(.institutional(institutional(alphaBeta: nil)))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "10", "α/β を変えてはいけない")
    }

    @Test("自施設プリセットは出典を持たず、名前を返す")
    func institutionalHasNoCitations() {
        let vm = SimpleCalcViewModel()
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        #expect(vm.activeCitations.isEmpty, "自施設プリセットに出典を帰属させてはいけない")
        #expect(vm.activeInstitutionalName == "自施設 前立腺")
    }

    @Test("値を手で変えると自施設プリセットの帰属も消える")
    func institutionalNameClearsOnEdit() {
        let vm = SimpleCalcViewModel()
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        vm.totalDoseText = "61"
        #expect(vm.activeInstitutionalName == nil)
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

Expected: `PresetSelection` と `apply(_:)` が存在せずコンパイルエラー

- [ ] **Step 3: `PresetSelection` を作る**

`app/PocketRT/Core/PresetSelection.swift` を新規作成する。

```swift
import Foundation

/// プリセットの選択結果。内蔵と自施設のどちらから来たかを保つ。
///
/// 適用処理を一本化するために包んでいる。由来を落として値だけを渡すと、
/// 出典の帰属を正しく判定できなくなる。
enum PresetSelection: Identifiable, Sendable {
    case builtIn(FractionationPreset)
    case institutional(InstitutionalPreset)

    var id: String {
        switch self {
        case .builtIn(let p): "builtin_\(p.id)"
        case .institutional(let p): "institutional_\(p.id)"
        }
    }

    var totalDose: Double {
        switch self {
        case .builtIn(let p): p.totalDose
        case .institutional(let p): p.totalDose
        }
    }

    var fractions: Int {
        switch self {
        case .builtIn(let p): p.fractions
        case .institutional(let p): p.fractions
        }
    }

    /// nil のときは α/β を変更しない。内蔵は必ず値を持つ。
    var alphaBeta: Double? {
        switch self {
        case .builtIn(let p): p.recommendedAlphaBeta
        case .institutional(let p): p.alphaBeta
        }
    }

    /// 内蔵プリセットの出典。自施設プリセットは出典を持ちえない。
    var citations: [Citation] {
        switch self {
        case .builtIn(let p): p.citations
        case .institutional: []
        }
    }

    /// 自施設プリセットの名前。内蔵は nil。
    var institutionalName: String? {
        switch self {
        case .builtIn: nil
        case .institutional(let p): p.name
        }
    }
}
```

- [ ] **Step 4: `SimpleCalcViewModel` を改める**

`appliedPreset` の型を `PresetSelection?` に変え、`apply` を差し替える。既存の `activeCitations` は「入力がプリセットと一致するときだけ出典を返す」判定を持っているので、その判定を使い回す。

```swift
    @ObservationIgnored private var appliedPreset: PresetSelection?

    /// 現在の入力がプリセットと一致しているか。
    /// 一致しない場合は、利用者が値を変えたのでプリセットに帰属しない。
    private var matchesAppliedPreset: Bool {
        guard let p = appliedPreset,
              Double(totalDoseText) == p.totalDose,
              Int(fractionsText) == p.fractions else { return false }
        return true
    }

    var activeCitations: [Citation] {
        guard matchesAppliedPreset else { return [] }
        return appliedPreset?.citations ?? []
    }

    /// 自施設プリセット由来のときだけ名前を返す。出典ではないので別の欄に出す。
    var activeInstitutionalName: String? {
        guard matchesAppliedPreset else { return nil }
        return appliedPreset?.institutionalName
    }

    func apply(_ selection: PresetSelection) {
        totalDoseText = selection.totalDose == selection.totalDose.rounded()
            ? "\(Int(selection.totalDose))"
            : String(format: "%.2f", selection.totalDose)
        fractionsText = "\(selection.fractions)"
        if let ab = selection.alphaBeta {
            alphaBetaText = ab == ab.rounded()
                ? "\(Int(ab))"
                : String(format: "%.1f", ab)
        }
        appliedPreset = selection
    }
```

既存の `activeCitations` の実装が上と異なる形（`guard let p = appliedPreset, ...` を直接書いている）であれば、上の形に置き換える。判定の中身は変えない。

- [ ] **Step 5: `ScheduleViewModel` を同じ形に改める**

`ScheduleViewModel` は α/β を扱わないため、`apply` は線量と分割数だけを入れる。

```swift
    @ObservationIgnored private var appliedPreset: PresetSelection?

    private var matchesAppliedPreset: Bool {
        guard let p = appliedPreset,
              Double(totalDoseText) == p.totalDose,
              Int(fractionsText) == p.fractions else { return false }
        return true
    }

    var activeCitations: [Citation] {
        guard matchesAppliedPreset else { return [] }
        return appliedPreset?.citations ?? []
    }

    var activeInstitutionalName: String? {
        guard matchesAppliedPreset else { return nil }
        return appliedPreset?.institutionalName
    }

    func apply(_ selection: PresetSelection) {
        totalDoseText = selection.totalDose == selection.totalDose.rounded()
            ? "\(Int(selection.totalDose))"
            : String(format: "%.2f", selection.totalDose)
        fractionsText = "\(selection.fractions)"
        appliedPreset = selection
    }
```

- [ ] **Step 6: `MultiCourseViewModel` を改める**

こちらは出典を表示していないため、値を入れるだけでよい。

```swift
    func apply(_ selection: PresetSelection, to course: CourseInput) {
        course.totalDoseText = selection.totalDose == selection.totalDose.rounded()
            ? "\(Int(selection.totalDose))"
            : String(format: "%.2f", selection.totalDose)
        course.fractionsText = "\(selection.fractions)"
        if let ab = selection.alphaBeta {
            course.alphaBetaText = ab == ab.rounded()
                ? "\(Int(ab))"
                : String(format: "%.1f", ab)
        }
    }
```

- [ ] **Step 7: 3 つの View の呼び出しを合わせる**

`SimpleCalcView.swift`、`ScheduleView.swift` の `PresetSheet { preset in vm.apply(preset: preset) }` を次に変える。

```swift
                PresetSheet { selection in
                    vm.apply(selection)
                }
```

`MultiCourseView.swift` は次に変える。

```swift
                PresetSheet { selection in
                    vm.apply(selection, to: target)
                }
```

`PresetSheet` の `onSelect` の型は Task 5 で `(PresetSelection) -> Void` に変える。本タスクの時点では `PresetSheet` 側も合わせて型だけ変更しておく。

```swift
struct PresetSheet: View {
    let onSelect: (PresetSelection) -> Void
```

`PresetSheet` 内の `onSelect(p)` は `onSelect(.builtIn(p))` に変える。

- [ ] **Step 8: 自施設の名前を表示する**

`SimpleCalcView.swift:63` 付近の出典表示の直後に足す。

```swift
                                    if let name = vm.activeInstitutionalName {
                                        Text("自施設のプロトコル: \(name)")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
```

`ScheduleView.swift:112` 付近にも同じものを足す。**出典の欄に自施設プリセットの名前を出してはならない。** 名前は出典ではない。

- [ ] **Step 9: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 140 tests in 24 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 10: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Core/PresetSelection.swift app/PocketRT/Features app/PocketRT/Shared/PresetSheet.swift \
        app/PocketRTTests/PresetSelectionTests.swift app/PocketRT/Localizable.xcstrings app/PocketRT.xcodeproj/project.pbxproj
git commit -m "refactor: プリセットの適用経路を PresetSelection に一本化した

内蔵と自施設で apply を二重に持つと 3 つの ViewModel で 6 メソッドになる。
由来を保ったまま包む型を作り、単一の経路にした。

自施設プリセットは出典を持ちえないため activeCitations は空を返し、
代わりに名前を別の欄に出す。出典の欄に名前を出すと、名前が出典で
あるかのように読める。

α/β を持たない自施設プリセットを選んでも α/β を変更しない。"
```

---

## Task 5: 選択シートに自施設節と編集導線を足す

**Files:**
- Create: `app/PocketRT/Features/Preset/PresetStoreModel.swift`
- Modify: `app/PocketRT/Shared/PresetSheet.swift`
- Create: `app/PocketRTTests/PresetStoreModelTests.swift`

**Interfaces:**
- Consumes: Task 3 の `InstitutionalPresetStore`、Task 4 の `PresetSelection`
- Produces:
  - `@Observable final class PresetStoreModel`（`presets: [InstitutionalPreset]`, `hiddenBuiltInKeys: Set<String>`, `visibleBuiltIns(category:) -> [FractionationPreset]`, `add(_:)`, `update(_:)`, `delete(id:)`, `setHidden(_:key:)`）

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/PresetStoreModelTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("自施設プリセットの保持")
struct PresetStoreModelTests {

    private func tempStore() -> InstitutionalPresetStore {
        InstitutionalPresetStore(fileURL: FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-model-\(UUID().uuidString).json"))
    }

    private func sample(_ name: String) -> InstitutionalPreset {
        InstitutionalPreset(id: UUID().uuidString, name: name, totalDose: 60,
                            fractions: 20, alphaBeta: nil, note: nil,
                            createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("追加した内容が保存され、読み直せる")
    func addPersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.add(sample("自施設 A"))
        // 別インスタンスで読み直す
        let reloaded = PresetStoreModel(store: store)
        #expect(reloaded.presets.map(\.name) == ["自施設 A"])
    }

    @Test("削除した内容が保存される")
    func deletePersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let p = sample("自施設 A")
        model.add(p)
        model.delete(id: p.id)
        #expect(PresetStoreModel(store: store).presets.isEmpty)
    }

    @Test("非表示にした内蔵プリセットが一覧から消え、設定が保存される")
    func hidingBuiltInPersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.setHidden(true, key: "srt_acoustic_neuroma")
        #expect(!model.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
        let reloaded = PresetStoreModel(store: store)
        #expect(reloaded.hiddenBuiltInKeys.contains("srt_acoustic_neuroma"))
        #expect(!reloaded.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
    }

    @Test("非表示を戻すと一覧に復帰する")
    func unhidingRestores() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.setHidden(true, key: "srt_acoustic_neuroma")
        model.setHidden(false, key: "srt_acoustic_neuroma")
        #expect(model.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
    }

    @Test("読み込みに失敗した場合は保存せず、既存のファイルを壊さない")
    func doesNotOverwriteWhenLoadFailed() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-broken-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        // 外側は正しいが本文が壊れているファイル。部分書き込みや手動編集で起こる。
        let broken = #"{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}"#
        try Data(broken.utf8).write(to: url)

        let model = PresetStoreModel(store: InstitutionalPresetStore(fileURL: url))
        #expect(model.loadFailure != nil, "読めなかったことを利用者に伝えられなければならない")

        // この状態で編集しても、元のファイルを上書きしない
        model.add(InstitutionalPreset(id: "x", name: "追加", totalDose: 60, fractions: 20,
                                      alphaBeta: nil, note: nil, createdAt: Date(timeIntervalSince1970: 0)))
        let after = try String(contentsOf: url, encoding: .utf8)
        #expect(after == broken, "読めなかっただけの登録を上書きで消してはいけない")
    }

    @Test("非表示にしていない内蔵プリセットは全件見える")
    func nothingHiddenByDefault() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let total = PresetCategory.allCases.reduce(0) { $0 + model.visibleBuiltIns(category: $1).count }
        #expect(total == 18)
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

Expected: `PresetStoreModel` が存在せずコンパイルエラー

- [ ] **Step 3: `PresetStoreModel` を作る**

`app/PocketRT/Features/Preset/PresetStoreModel.swift` を新規作成する。

```swift
import Foundation
import Observation

/// 自施設プリセットと内蔵プリセットの非表示設定を保持する。
///
/// 変更のたびに保存する。件数が少なく（想定は数十件）、
/// 保存の失敗を利用者が気づかないまま作業を続ける方が害が大きいため。
@Observable
final class PresetStoreModel {
    private(set) var presets: [InstitutionalPreset] = []
    private(set) var hiddenBuiltInKeys: Set<String> = []
    /// 保存に失敗したときの理由。nil なら直近の保存は成功している。
    private(set) var lastSaveError: String?

    @ObservationIgnored private let store: InstitutionalPresetStore

    /// 読み込みに失敗したか。失敗している間は保存しない。
    /// 空のまま上書きすると、読めなかっただけの登録が本当に消えるため。
    private(set) var loadFailure: String?

    init(store: InstitutionalPresetStore) {
        self.store = store
        do {
            let data = try store.load()
            presets = data.presets
            hiddenBuiltInKeys = Set(data.hiddenBuiltInKeys)
        } catch InstitutionalPresetStoreError.unsupportedSchemaVersion(let v) {
            loadFailure = String(localized: "保存データが新しい形式です（version \(v)）。アプリを更新してください。誤って上書きしないよう、変更は保存されません。")
        } catch {
            loadFailure = String(localized: "保存データを読めませんでした。誤って上書きしないよう、変更は保存されません。")
        }
    }

    /// 非表示にしていない内蔵プリセット
    func visibleBuiltIns(category: PresetCategory) -> [FractionationPreset] {
        FractionationPresets.byCategory(category).filter { !hiddenBuiltInKeys.contains($0.id) }
    }

    func add(_ preset: InstitutionalPreset) {
        presets.append(preset)
        persist()
    }

    func update(_ preset: InstitutionalPreset) {
        guard let i = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[i] = preset
        persist()
    }

    func delete(id: String) {
        presets.removeAll { $0.id == id }
        persist()
    }

    func setHidden(_ hidden: Bool, key: String) {
        if hidden { hiddenBuiltInKeys.insert(key) } else { hiddenBuiltInKeys.remove(key) }
        persist()
    }

    private func persist() {
        // 読み込みに失敗している間は保存しない。空の状態で上書きすると、
        // 読めなかっただけで残っていた登録が本当に消える。
        guard loadFailure == nil else { return }
        let data = InstitutionalPresetData(
            schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
            presets: presets,
            hiddenBuiltInKeys: hiddenBuiltInKeys.sorted())
        do {
            try store.save(data)
            lastSaveError = nil
        } catch {
            lastSaveError = String(localized: "保存に失敗しました")
        }
    }
}
```

- [ ] **Step 4: `PresetSheet` に自施設節を足す**

`app/PocketRT/Shared/PresetSheet.swift` を変える。`PresetStoreModel` を受け取り、先頭に「自施設のプロトコル」節を置く。内蔵は `model.visibleBuiltIns(category:)` から取る。

```swift
struct PresetSheet: View {
    let onSelect: (PresetSelection) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var showEditor = false
    let model: PresetStoreModel

    var body: some View {
        NavigationStack {
            List {
                if !model.presets.isEmpty {
                    Section {
                        ForEach(model.presets) { p in
                            Button {
                                onSelect(.institutional(p))
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(p.name).foregroundStyle(.primary)
                                        Spacer()
                                        Text(p.regimenLabel)
                                            .font(.callout.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    if let note = p.note, !note.isEmpty {
                                        Text(note).font(.caption2).foregroundStyle(.tertiary)
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("自施設のプロトコル")
                    }
                }

                ForEach(PresetCategory.allCases) { cat in
                    let items = model.visibleBuiltIns(category: cat)
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { p in
                                Button {
                                    onSelect(.builtIn(p))
                                    dismiss()
                                } label: {
                                    // 既存の内容をそのまま使う
                                }
                            }
                        } header: {
                            Text(cat.displayName)
                        }
                    }
                }

                Section {
                    Text("プリセットは代表的なレジメン例の参考表示です。施設のプロトコルと最新のガイドラインを必ず参照してください。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("プリセットから選ぶ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("編集") { showEditor = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
            .sheet(isPresented: $showEditor) {
                PresetEditorView(model: model)
            }
        }
    }
}
```

内蔵プリセットの行の中身（`Text(p.site)` から `note` まで）は既存のものをそのまま使う。`Section(cat.displayName)` を `header:` の形に変えているのは、`displayName` が `String` で問題ないものの、自施設節と書き方を揃えるためである。

**注意**: 末尾の説明文の「施設プロトコル・最新ガイドライン」は並列の中黒なので、上のとおり「施設のプロトコルと最新のガイドライン」に直す。

`PresetEditorView` は Task 6 で作る。本タスクでは空の `NavigationStack { Text("編集") }` を置いてビルドを通し、Task 6 で中身を入れる。

- [ ] **Step 5: 3 つの View に `model` を渡す**

`PresetStoreModel` はアプリで 1 つを共有する。`PocketRTApp.swift` で作り、`.environment()` で配る。

```swift
@main
struct PocketRTApp: App {
    @State private var presetStore = PresetStoreModel(
        store: InstitutionalPresetStore(
            fileURL: (try? InstitutionalPresetStore.defaultURL())
                ?? FileManager.default.temporaryDirectory.appendingPathComponent("institutional-presets.json")))
    ...
```

`RootView` などの最上位に `.environment(presetStore)` を付け、3 つの View で `@Environment(PresetStoreModel.self) private var presetStore` として受け、`PresetSheet(onSelect: ..., model: presetStore)` を渡す。

`defaultURL()` が失敗した場合に一時ディレクトリへ退避するのは、保存先が取れないだけでアプリが起動しなくなる事態を避けるためである。この場合の保存はアプリの再インストールで失われるが、起動できないよりよい。

- [ ] **Step 6: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 145 tests in 25 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 7: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Features/Preset app/PocketRT/Shared/PresetSheet.swift app/PocketRT/PocketRTApp.swift \
        app/PocketRT/Features/SimpleCalc app/PocketRT/Features/Schedule app/PocketRT/Features/MultiCourse \
        app/PocketRTTests/PresetStoreModelTests.swift app/PocketRT/Localizable.xcstrings app/PocketRT.xcodeproj/project.pbxproj
git commit -m "feat: 選択シートに自施設のプロトコル節を足した

内蔵の 5 分類とは別の節にする。節が分かれていること自体が
出典の有無の区別になる。自施設プリセットが 1 件もないときは
節ごと出さない。

非表示にした内蔵プリセットは一覧から消える。値は変えられない。"
```

---

## Task 6: 編集画面

**Files:**
- Create: `app/PocketRT/Features/Preset/PresetEditorView.swift`
- Create: `app/PocketRT/Features/Preset/PresetFormView.swift`
- Create: `app/PocketRT/Features/Preset/PresetValidator.swift`
- Create: `app/PocketRTTests/PresetValidatorTests.swift`

**Interfaces:**
- Consumes: Task 5 の `PresetStoreModel`
- Produces: `enum PresetValidator`（`validate(name:totalDose:fractions:alphaBeta:note:) -> Result<InstitutionalPresetDraft, PresetValidationError>`）

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/PresetValidatorTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("自施設プリセットの入力検証")
struct PresetValidatorTests {

    private func validate(name: String = "前立腺癌根治", dose: String = "60",
                          fx: String = "20", ab: String = "", note: String = "")
        -> Result<InstitutionalPresetDraft, PresetValidationError> {
        PresetValidator.validate(name: name, totalDose: dose, fractions: fx, alphaBeta: ab, note: note)
    }

    @Test("正しい入力は通る")
    func acceptsValidInput() throws {
        let d = try validate().get()
        #expect(d.name == "前立腺癌根治")
        #expect(d.totalDose == 60)
        #expect(d.fractions == 20)
        #expect(d.alphaBeta == nil)
    }

    @Test("α/β は空でよく、その場合は nil")
    func alphaBetaIsOptional() throws {
        #expect(try validate(ab: "").get().alphaBeta == nil)
        #expect(try validate(ab: "1.5").get().alphaBeta == 1.5)
    }

    @Test("名前が空白のみなら弾く")
    func rejectsBlankName() {
        #expect(validate(name: "   ") == .failure(.nameEmpty))
        #expect(validate(name: "") == .failure(.nameEmpty))
    }

    @Test("名前が 40 文字を超えたら弾く")
    func rejectsLongName() {
        #expect(validate(name: String(repeating: "あ", count: 41)) == .failure(.nameTooLong))
        #expect((try? validate(name: String(repeating: "あ", count: 40)).get()) != nil)
    }

    @Test("総線量の範囲外を弾く")
    func rejectsDoseOutOfRange() {
        #expect(validate(dose: "0") == .failure(.totalDoseOutOfRange))
        #expect(validate(dose: "200.1") == .failure(.totalDoseOutOfRange))
        #expect(validate(dose: "abc") == .failure(.totalDoseOutOfRange))
    }

    @Test("無限大と巨大な指数表記を弾く")
    func rejectsNonFinite() {
        #expect(validate(dose: "inf") == .failure(.totalDoseOutOfRange))
        #expect(validate(dose: "1e309") == .failure(.totalDoseOutOfRange))
        #expect(validate(ab: "inf") == .failure(.alphaBetaOutOfRange))
    }

    @Test("分割数の範囲外を弾く")
    func rejectsFractionsOutOfRange() {
        #expect(validate(fx: "0") == .failure(.fractionsOutOfRange))
        #expect(validate(fx: "100") == .failure(.fractionsOutOfRange))
        #expect(validate(fx: "1.5") == .failure(.fractionsOutOfRange))
    }

    @Test("α/β の範囲外を弾く")
    func rejectsAlphaBetaOutOfRange() {
        #expect(validate(ab: "0.4") == .failure(.alphaBetaOutOfRange))
        #expect(validate(ab: "30.1") == .failure(.alphaBetaOutOfRange))
    }

    @Test("読み込みに失敗しているときは編集の導線を出さない")
    func editingDisabledWhenLoadFailed() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-editor-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}"#.utf8).write(to: url)

        let model = PresetStoreModel(store: InstitutionalPresetStore(fileURL: url))
        #expect(model.loadFailure != nil, "読めなかったことを保持していなければならない")

        // この状態で追加しても保存されない。UI 側で導線を出さないことの根拠になる
        model.add(InstitutionalPreset(id: "x", name: "追加", totalDose: 60, fractions: 20,
                                      alphaBeta: nil, note: nil, createdAt: Date(timeIntervalSince1970: 0)))
        let after = try String(contentsOf: url, encoding: .utf8)
        #expect(after.contains("not-an-array"), "元のファイルを上書きしてはいけない")
    }

    @Test("メモが 100 文字を超えたら弾く")
    func rejectsLongNote() {
        #expect(validate(note: String(repeating: "あ", count: 101)) == .failure(.noteTooLong))
    }

    @Test("前後の空白は落とす")
    func trimsWhitespace() throws {
        #expect(try validate(name: "  前立腺  ").get().name == "前立腺")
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

Expected: `PresetValidator` が存在せずコンパイルエラー

- [ ] **Step 3: 検証を作る**

`app/PocketRT/Features/Preset/PresetValidator.swift` を新規作成する。

```swift
import Foundation

/// 検証を通った入力
struct InstitutionalPresetDraft: Equatable, Sendable {
    var name: String
    var totalDose: Double
    var fractions: Int
    var alphaBeta: Double?
    var note: String?
}

enum PresetValidationError: Error, Equatable, Sendable {
    case nameEmpty
    case nameTooLong
    case totalDoseOutOfRange
    case fractionsOutOfRange
    case alphaBetaOutOfRange
    case noteTooLong

    var message: LocalizedStringResource {
        switch self {
        case .nameEmpty:            "名前を入力してください"
        case .nameTooLong:          "名前は 40 文字までです"
        case .totalDoseOutOfRange:  "総線量は 0.1〜200 Gy で入力してください"
        case .fractionsOutOfRange:  "分割数は 1〜99 で入力してください"
        case .alphaBetaOutOfRange:  "α/β は 0.5〜30 Gy で入力してください"
        case .noteTooLong:          "メモは 100 文字までです"
        }
    }
}

enum PresetValidator {
    /// 有限であることを必ず確認する。
    /// Double("inf") と Double("1e309") は +∞ を返し、範囲の比較を
    /// すり抜けうる。TPS からの貼り付けで到達する経路がある。
    private static func finite(_ s: String) -> Double? {
        guard let v = Double(s), v.isFinite else { return nil }
        return v
    }

    static func validate(name: String, totalDose: String, fractions: String,
                         alphaBeta: String, note: String)
        -> Result<InstitutionalPresetDraft, PresetValidationError> {

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return .failure(.nameEmpty) }
        guard trimmedName.count <= 40 else { return .failure(.nameTooLong) }

        guard let dose = finite(totalDose), dose >= 0.1, dose <= 200 else {
            return .failure(.totalDoseOutOfRange)
        }

        guard let fx = Int(fractions), fx >= 1, fx <= 99 else {
            return .failure(.fractionsOutOfRange)
        }

        let trimmedAB = alphaBeta.trimmingCharacters(in: .whitespacesAndNewlines)
        var ab: Double?
        if !trimmedAB.isEmpty {
            guard let v = finite(trimmedAB), v >= 0.5, v <= 30 else {
                return .failure(.alphaBetaOutOfRange)
            }
            ab = v
        }

        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedNote.count <= 100 else { return .failure(.noteTooLong) }

        return .success(InstitutionalPresetDraft(
            name: trimmedName, totalDose: dose, fractions: fx,
            alphaBeta: ab, note: trimmedNote.isEmpty ? nil : trimmedNote))
    }
}
```

- [ ] **Step 4: 入力フォームを作る**

`app/PocketRT/Features/Preset/PresetFormView.swift` を新規作成する。追加と編集の両方に使う。

```swift
import SwiftUI

/// 自施設プリセットの入力フォーム。追加と編集の両方に使う。
struct PresetFormView: View {
    let existing: InstitutionalPreset?
    let onSave: (InstitutionalPresetDraft) -> Void

    @State private var name = ""
    @State private var totalDose = ""
    @State private var fractions = ""
    @State private var alphaBeta = ""
    @State private var note = ""
    @State private var error: PresetValidationError?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前", text: $name)
                    HStack {
                        TextField("総線量", text: $totalDose).keyboardType(.decimalPad)
                        Text("Gy").foregroundStyle(.secondary)
                    }
                    HStack {
                        TextField("分割数", text: $fractions).keyboardType(.numberPad)
                        Text("Fr").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("線量分割")
                }

                Section {
                    HStack {
                        TextField("α/β（任意）", text: $alphaBeta).keyboardType(.decimalPad)
                        Text("Gy").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("α/β")
                } footer: {
                    Text("空欄にすると、このプリセットを選んでも α/β を変更しません。プロトコルが α/β を定めていない場合は空欄にしてください。")
                }

                Section {
                    TextField("メモ（任意）", text: $note, axis: .vertical)
                } footer: {
                    Text("同時併用化療の有無など、線量分割だけでは表せない条件を書けます。")
                }

                if let error {
                    Section {
                        Text(error.message).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(existing == nil ? "プリセットを追加" : "プリセットを編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let e = existing else { return }
        name = e.name
        totalDose = e.totalDose == e.totalDose.rounded() ? "\(Int(e.totalDose))" : String(format: "%.2f", e.totalDose)
        fractions = "\(e.fractions)"
        if let ab = e.alphaBeta {
            alphaBeta = ab == ab.rounded() ? "\(Int(ab))" : String(format: "%.1f", ab)
        }
        note = e.note ?? ""
    }

    private func save() {
        switch PresetValidator.validate(name: name, totalDose: totalDose,
                                        fractions: fractions, alphaBeta: alphaBeta, note: note) {
        case .success(let draft):
            error = nil
            onSave(draft)
            dismiss()
        case .failure(let e):
            error = e
        }
    }
}
```

- [ ] **Step 5: 編集画面を作る**

`app/PocketRT/Features/Preset/PresetEditorView.swift` を、Task 5 で置いた仮の中身から差し替える。

```swift
import SwiftUI

/// 自施設プリセットの管理と、内蔵プリセットの表示切り替え。
struct PresetEditorView: View {
    let model: PresetStoreModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing: InstitutionalPreset?
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.presets) { p in
                        Button {
                            editing = p
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name).foregroundStyle(.primary)
                                    if let note = p.note, !note.isEmpty {
                                        Text(note).font(.caption2).foregroundStyle(.tertiary)
                                    }
                                }
                                Spacer()
                                Text(p.regimenLabel)
                                    .font(.callout.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { model.delete(id: model.presets[i].id) }
                    }
                    Button {
                        showAdd = true
                    } label: {
                        Label("プリセットを追加", systemImage: "plus")
                    }
                } header: {
                    Text("自施設のプロトコル")
                }

                ForEach(PresetCategory.allCases) { cat in
                    Section {
                        ForEach(FractionationPresets.byCategory(cat)) { p in
                            Toggle(isOn: Binding(
                                get: { !model.hiddenBuiltInKeys.contains(p.id) },
                                set: { model.setHidden(!$0, key: p.id) }
                            )) {
                                HStack {
                                    Text(p.site)
                                    Spacer()
                                    Text(p.regimenLabel)
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    } header: {
                        Text(cat.displayName)
                    }
                }

                Section {
                    Text("内蔵プリセットは一覧での表示を切り替えられますが、線量分割と出典は変更できません。値を書き換えると、出典を表示したまま中身が別のものになるためです。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // 読み込みに失敗している間は保存を止めている。利用者に伝えないと、
                // 登録も編集も無言で効かなくなり、理由が分からない状態になる。
                // 一覧の先頭に置いて、操作を始める前に目に入るようにする。
                if let err = model.loadFailure {
                    Section {
                        Label {
                            Text(err)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                        .font(.caption)
                    }
                }

                if let err = model.lastSaveError {
                    Section {
                        Text(err).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle("プリセットの管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                PresetFormView(existing: nil) { draft in
                    model.add(InstitutionalPreset(
                        id: UUID().uuidString, name: draft.name, totalDose: draft.totalDose,
                        fractions: draft.fractions, alphaBeta: draft.alphaBeta,
                        note: draft.note, createdAt: Date()))
                }
            }
            .sheet(item: $editing) { p in
                PresetFormView(existing: p) { draft in
                    model.update(InstitutionalPreset(
                        id: p.id, name: draft.name, totalDose: draft.totalDose,
                        fractions: draft.fractions, alphaBeta: draft.alphaBeta,
                        note: draft.note, createdAt: p.createdAt))
                }
            }
        }
    }
}
```

内蔵プリセットの行は `Toggle` の中に線量分割を読み取り専用で表示する。**編集できないことが見て分かる状態**にするためである。

**読み込みに失敗しているときは、追加と編集の導線を出さない。** 保存されない操作を利用者にさせるのは誤りである。`model.loadFailure != nil` のとき、「プリセットを追加」ボタンと自施設プリセットの行のタップを無効にする。内蔵プリセットの表示切り替えも同様に無効にする。

```swift
                    Button {
                        showAdd = true
                    } label: {
                        Label("プリセットを追加", systemImage: "plus")
                    }
                    .disabled(model.loadFailure != nil)
```

- [ ] **Step 6: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 155 tests in 26 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 7: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Features/Preset app/PocketRTTests/PresetValidatorTests.swift \
        app/PocketRT/Localizable.xcstrings app/PocketRT.xcodeproj/project.pbxproj
git commit -m "feat: 自施設プリセットの編集画面を追加した

追加・編集・削除と、内蔵プリセットの表示切り替えを 1 画面で行う。

内蔵プリセットは線量分割を読み取り専用で表示し、トグルだけを
操作できるようにした。編集できないことが見て分かる状態にするため。

検証は Double(_:) の結果が有限であることを必ず確認する。
Double(\"inf\") と Double(\"1e309\") は +∞ を返し、範囲の比較を
すり抜けうる。"
```

---

## Task 7: 書き出しと読み込み

**Files:**
- Modify: `app/PocketRT/Core/InstitutionalPresetStore.swift`
- Modify: `app/PocketRT/Features/Preset/PresetStoreModel.swift`
- Modify: `app/PocketRT/Features/Preset/PresetEditorView.swift`
- Modify: `app/PocketRTTests/InstitutionalPresetStoreTests.swift`

**Interfaces:**
- Consumes: Task 3 の store、Task 5 の `PresetStoreModel`
- Produces: `PresetStoreModel.exportData() -> Data?`、`PresetStoreModel.importData(_ data: Data) -> ImportResult`

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/InstitutionalPresetStoreTests.swift` の `InstitutionalPresetStoreTests` struct の末尾に足す。

```swift
    @Test("書き出しと読み込みの往復で内容が一致する")
    func exportImportRoundTrip() throws {
        let store = tempStore2()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let p = sample(name: "自施設 A")
        model.add(p)
        model.setHidden(true, key: "palliative_bone_single")

        let exported = model.exportData()
        #expect(exported != nil)

        // 別の空の store に読み込む
        let store2 = tempStore2()
        defer { try? FileManager.default.removeItem(at: store2.fileURL) }
        let model2 = PresetStoreModel(store: store2)
        let result = model2.importData(exported!)
        #expect(result == .success(added: 1, updated: 0))
        #expect(model2.presets.map(\.name) == ["自施設 A"])
        #expect(model2.hiddenBuiltInKeys.contains("palliative_bone_single"))
    }

    @Test("読み込みは既存を消さず、id 一致は上書きする")
    func importMergesWithoutDeleting() throws {
        let store = tempStore2()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let keep = sample(name: "残るもの")
        let target = sample(name: "上書き前")
        model.add(keep)
        model.add(target)

        var updated = target
        updated.name = "上書き後"
        let payload = try JSONEncoder().encode(InstitutionalPresetData(
            schemaVersion: 1, presets: [updated], hiddenBuiltInKeys: []))

        let result = model.importData(payload)
        #expect(result == .success(added: 0, updated: 1))
        #expect(model.presets.count == 2, "既存が消えてはいけない")
        #expect(model.presets.contains { $0.name == "残るもの" })
        #expect(model.presets.contains { $0.name == "上書き後" })
    }

    @Test("読み込みは壊れた保存ファイルからの復旧手段になる")
    func importRecoversFromCorruptedStore() throws {
        let store = tempStore2()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        // 外側は正しいが本文が壊れているファイル
        try Data(#"{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}"#.utf8)
            .write(to: store.fileURL)

        let model = PresetStoreModel(store: store)
        #expect(model.loadFailure != nil, "読めなかったことを保持していなければならない")

        // 書き出しておいたファイルの内容
        let payload = try JSONEncoder().encode(InstitutionalPresetData(
            schemaVersion: 1, presets: [sample(name: "復旧したもの")],
            hiddenBuiltInKeys: ["srt_acoustic_neuroma"]))

        #expect(model.importData(payload) == .replaced(count: 1))
        #expect(model.loadFailure == nil, "復旧したら保存を再開できなければならない")
        #expect(model.presets.map(\.name) == ["復旧したもの"])

        // 実際に保存されていること（別インスタンスで読み直す）
        let reloaded = PresetStoreModel(store: InstitutionalPresetStore(fileURL: store.fileURL))
        #expect(reloaded.loadFailure == nil)
        #expect(reloaded.presets.map(\.name) == ["復旧したもの"])
        #expect(reloaded.hiddenBuiltInKeys.contains("srt_acoustic_neuroma"))
    }

    @Test("未知の schemaVersion は読み込まない")
    func importRejectsUnknownVersion() throws {
        let store = tempStore2()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.add(sample(name: "既存"))
        let payload = Data(#"{"schemaVersion":99,"presets":[],"hiddenBuiltInKeys":[]}"#.utf8)
        #expect(model.importData(payload) == .unsupportedVersion(99))
        #expect(model.presets.count == 1, "失敗しても既存を壊さない")
    }

    @Test("壊れた JSON は読み込まない")
    func importRejectsCorrupted() throws {
        let store = tempStore2()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.add(sample(name: "既存"))
        #expect(model.importData(Data("壊れている".utf8)) == .invalidFormat)
        #expect(model.presets.count == 1)
    }
```

`tempStore2()` と `sample(name:)` をこの struct のヘルパとして使えるよう、既存の `tempURL()` と `sample(name:)` を流用する。`tempStore2()` は次を足す。

```swift
    private func tempStore2() -> InstitutionalPresetStore {
        InstitutionalPresetStore(fileURL: tempURL())
    }
```

- [ ] **Step 2: テストが失敗することを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|TEST FAILED" | head -5
```

Expected: `exportData` と `importData` が存在せずコンパイルエラー

- [ ] **Step 3: 書き出しと読み込みを実装する**

`app/PocketRT/Features/Preset/PresetStoreModel.swift` に足す。

```swift
enum ImportResult: Equatable, Sendable {
    case success(added: Int, updated: Int)
    /// 壊れた保存ファイルを、読み込んだ内容で置き換えた
    case replaced(count: Int)
    case unsupportedVersion(Int)
    case invalidFormat
}

extension PresetStoreModel {
    /// 現在の内容を JSON にする
    func exportData() -> Data? {
        let data = InstitutionalPresetData(
            schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
            presets: presets, hiddenBuiltInKeys: hiddenBuiltInKeys.sorted())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(data)
    }

    /// 読み込む。既存は消さず、id が一致するものだけ上書きする。
    @discardableResult
    func importData(_ raw: Data) -> ImportResult {
        struct VersionProbe: Decodable { let schemaVersion: Int }
        if let probe = try? JSONDecoder().decode(VersionProbe.self, from: raw),
           probe.schemaVersion != InstitutionalPresetStore.currentSchemaVersion {
            return .unsupportedVersion(probe.schemaVersion)
        }
        guard let decoded = try? JSONDecoder().decode(InstitutionalPresetData.self, from: raw) else {
            return .invalidFormat
        }

        // 保存ファイルが壊れて読めなかった場合、既存の内容は存在しないので
        // 合流しようがない。読み込んだ内容で置き換え、保存を再開する。
        // 書き出しておいたファイルからの読み込みが、行き止まりから抜ける
        // 唯一の手段になる。
        if loadFailure != nil {
            presets = decoded.presets
            hiddenBuiltInKeys = Set(decoded.hiddenBuiltInKeys)
            loadFailure = nil
            persist()
            return .replaced(count: decoded.presets.count)
        }

        var added = 0, updated = 0
        for p in decoded.presets {
            if let i = presets.firstIndex(where: { $0.id == p.id }) {
                presets[i] = p
                updated += 1
            } else {
                presets.append(p)
                added += 1
            }
        }
        hiddenBuiltInKeys.formUnion(decoded.hiddenBuiltInKeys)
        persist()
        return .success(added: added, updated: updated)
    }
}
```

`persist()` は `private` のままだと extension から呼べないため、`fileprivate` に変える。同一ファイル内に置くこと。

- [ ] **Step 4: 編集画面に導線を足す**

`PresetEditorView` のツールバーに書き出しと読み込みを足す。

```swift
    @State private var showImporter = false
    @State private var importMessage: String?
```

ツールバーの `.topBarLeading` に置く。

```swift
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        // 読み込みに失敗している間は書き出さない。空の内容を書き出しても
                        // 意味がなく、それを後で読み込むと本当に空になる。
                        if model.loadFailure == nil, let data = model.exportData() {
                            ShareLink(item: data, preview: SharePreview("PocketRT のプリセット")) {
                                Label("書き出す", systemImage: "square.and.arrow.up")
                            }
                        }
                        Button {
                            showImporter = true
                        } label: {
                            Label("読み込む", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
```

`.fileImporter` を付ける。

```swift
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                guard url.startAccessingSecurityScopedResource() else { return }
                defer { url.stopAccessingSecurityScopedResource() }
                guard let data = try? Data(contentsOf: url) else {
                    importMessage = String(localized: "ファイルを読めませんでした")
                    return
                }
                switch model.importData(data) {
                case .success(let added, let updated):
                    importMessage = String(localized: "\(added) 件を追加、\(updated) 件を更新しました")
                case .replaced(let count):
                    importMessage = String(localized: "保存データを読めなかったため、読み込んだ \(count) 件で置き換えました")
                case .unsupportedVersion:
                    importMessage = String(localized: "このアプリが対応していない形式です")
                case .invalidFormat:
                    importMessage = String(localized: "ファイルの形式が正しくありません")
                }
            }
            .alert("読み込み", isPresented: Binding(
                get: { importMessage != nil },
                set: { if !$0 { importMessage = nil } }
            )) {
                Button("OK") { importMessage = nil }
            } message: {
                Text(importMessage ?? "")
            }
```

`ShareLink(item: Data)` が使えない場合は、一時ファイルに書き出して `ShareLink(item: URL)` を使う形に変える。その場合は変更した理由を報告すること。

`import UniformTypeIdentifiers` が必要になる。

- [ ] **Step 5: テストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 159 tests in 26 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 6: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Features/Preset app/PocketRTTests/InstitutionalPresetStoreTests.swift \
        app/PocketRT/Localizable.xcstrings app/PocketRT.xcodeproj/project.pbxproj
git commit -m "feat: 自施設プリセットの書き出しと読み込みを追加した

ネットワークを介さずファイルでやり取りする。プライバシーポリシーの
「本アプリはネットワーク通信を行いません」を守るため。

読み込みは既存を消さず、id が一致するものだけ上書きする。
未知の schemaVersion と壊れた JSON は読み込まず、既存を壊さない。"
```

---

## Task 8: 出典一覧に自施設節を足す

**Files:**
- Modify: `app/PocketRT/Features/Reference/CitationListView.swift`

**Interfaces:**
- Consumes: Task 5 の `PresetStoreModel`

- [ ] **Step 1: 自施設節を足す**

`CitationListView` に `PresetStoreModel` を渡し、先頭に節を置く。内蔵は `model.visibleBuiltIns(category:)` から取り、非表示にしたものは出典一覧からも消す。

```swift
struct CitationListView: View {
    @Environment(PresetStoreModel.self) private var model

    var body: some View {
        List {
            // 読み込みに失敗しているときは、自施設プリセットが 0 件なのか
            // 読めていないだけなのかを区別できるようにする。この画面は
            // アプリが何を根拠にしているかを確かめる場所なので、
            // 「登録がない」と「読めていない」を同じ見た目にしてはならない。
            if let err = model.loadFailure {
                Section {
                    Label {
                        Text(err)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                    .font(.caption)
                } header: {
                    Text("自施設のプロトコル")
                }
            } else if !model.presets.isEmpty {
                Section {
                    ForEach(model.presets) { p in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(p.name)
                                Spacer()
                                Text(p.regimenLabel)
                                    .font(.callout.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text("出典なし。利用者が登録")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text("自施設のプロトコル")
                }
            }

            ForEach(PresetCategory.allCases) { cat in
                let items = model.visibleBuiltIns(category: cat)
                if !items.isEmpty {
                    Section {
                        ForEach(items) { p in
                            // 既存の内容をそのまま使う
                        }
                    } header: {
                        Text(cat.displayName)
                    }
                }
            }
        }
        .navigationTitle("プリセットの出典")
        .navigationBarTitleDisplayMode(.inline)
    }
}
```

内蔵プリセットの行の中身（`Text(p.site)` から `CitationRow` まで）は既存のものをそのまま使う。

この画面は、アプリが何を根拠にしているかを利用者が確かめる場所である。自施設プリセットを隠すと、実際に選べるレジメンの一部が点検対象から外れる。

- [ ] **Step 2: ビルドとテストが通ることを確かめる**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|Test run with|TEST SUCCEEDED|TEST FAILED"
```

Expected: `Test run with 159 tests in 26 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 3: カタログを同期してコミット**

```bash
cd app
./tools/sync-strings.sh
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/PocketRT/Features/Reference/CitationListView.swift app/PocketRT/Localizable.xcstrings
git commit -m "feat: 出典一覧に自施設のプロトコル節を足した

各件に「出典なし。利用者が登録」を明示する。この画面はアプリが
何を根拠にしているかを利用者が確かめる場所であり、自施設プリセットを
隠すと、実際に選べるレジメンの一部が点検対象から外れる。

非表示にした内蔵プリセットは出典一覧からも消える。"
```

---

## Task 9: 手順書と CHANGELOG

**Files:**
- Modify: `app/docs/manual-tests.md`
- Modify: `app/CHANGELOG.md`

- [ ] **Step 1: 手動テストの項目を足す**

`app/docs/manual-tests.md` の `## 4. プリセット一覧` の直後に節を足す。

```markdown
## 4.5 自施設プリセット

- [ ] プリセットシートの「編集」から管理画面を開ける
- [ ] プリセットを追加すると、シートの先頭の「自施設のプロトコル」節に出る
- [ ] 追加したプリセットを選ぶと、線量と分割数が入る
- [ ] α/β を空欄で登録したプリセットを選んでも、α/β が変わらない
- [ ] α/β を入れて登録したプリセットを選ぶと、α/β も入る
- [ ] 自施設プリセットを選んだとき、結果欄に「自施設のプロトコル: 名前」が出て、**出典は出ない**
- [ ] 値を手で変えると「自施設のプロトコル: 名前」が消える
- [ ] 内蔵プリセットのトグルを切ると、シートと出典一覧の両方から消える
- [ ] 内蔵プリセットの線量分割は編集できない（トグルのみ操作できる）
- [ ] 出典一覧の「自施設のプロトコル」節に「出典なし。利用者が登録」がオレンジで出る
- [ ] 書き出したファイルを読み込むと、既存が消えずに合流する
- [ ] アプリを終了して再起動しても、登録と非表示設定が残る
- [ ] **削除しようとすると確認が出る。** 対象の名前と線量分割が表示される
- [ ] **確認をキャンセルすると削除されない**

### 保存データが壊れたときの振る舞い

自動テストで論理は固定しているが、画面に何が出るかは目で見ないと分からない。

保存ファイルを壊してから起動する。パスはシミュレータなら次で得られる。

```bash
CONT=$(xcrun simctl get_app_container booted jp.yoshiki.PocketRT data)
echo '{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}' \
  > "$CONT/Library/Application Support/institutional-presets.json"
```

- [ ] 編集画面の**先頭**に「保存データを読めませんでした」の警告が出る
- [ ] 追加・編集・削除・内蔵プリセットのトグルが**すべて無効**になっている
- [ ] 出典一覧の「自施設のプロトコル」節にも警告が出る（登録が 0 件なのか読めていないのかが区別できる）
- [ ] **書き出しの項目が出ない**（空の内容を書き出させない）
- [ ] 書き出しておいたファイルを読み込むと「読んだ N 件で置き換えました」と出て、警告が消える
- [ ] 置き換えの後、アプリを再起動しても内容が残っている

  > 【退行監視】読み込みに失敗すると `persist()` が保存を止める。これは登録を守るための仕組みだが、
  > 利用者に伝えないと「登録も編集も無言で効かない」状態になる。2026-08-06 の計画は
  > `lastSaveError`（保存の失敗）しか表示せず `loadFailure`（読み込みの失敗）を拾っていなかった。
  > また読み込みは、壊れた保存ファイルを置き換える唯一の復旧手段でもある。禁止すると行き止まりになる。

  > 【退行監視】内蔵プリセットの `id` は 2026-08-06 まで `UUID()` の既定値で、起動ごとに変わっていた。
  > 非表示設定は安定キーで保存しているため、`id` を UUID に戻すとこの項目が壊れる。
```

- [ ] **Step 2: CHANGELOG に記録する**

`app/CHANGELOG.md` の「## 未リリース」の「### 追加」の先頭に足す。

```markdown
- **自施設のプロトコルを登録できるようにした。** 施設ごとの線量分割をプリセットとして保存し、計算・予定・合算の各タブで選べる。α/β は任意で、空欄にすると選んでも α/β を変更しない。プロトコルが α/β を定めていないのに値を入れさせると、存在しない臨床的判断をアプリが作り出すことになるため
- 内蔵プリセットは一覧での表示を切り替えられるようにした。**値の編集はできない。** 内蔵は出典と一体で意味を持ち、線量を書き換えると出典を表示したまま中身が別のものになるため
- 自施設プリセットの書き出しと読み込みを追加した。ネットワークは介さない
- 出典の状態を 3 段階（一次文献 / ガイドライン / 根拠不明）で表せるようにした。ガイドラインは版と章を書けば読者が確かめられる出典であり、根拠を同定できていない状態とは区別する
```

- [ ] **Step 3: コミット**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add app/docs/manual-tests.md app/CHANGELOG.md
git commit -m "docs: 自施設プリセットの手動テストと CHANGELOG を追加した"
```

- [ ] **Step 4: 全体の最終確認**

```bash
cd app
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "Test run with|TEST SUCCEEDED"
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git status --short
```

Expected: `TEST SUCCEEDED` と、`git status` の出力なし

---

## 付録 A: コントローラが実施する仕上げ

実装タスクではない。`main` へマージした後にコントローラが行う。

### A1: シミュレータでの確認

`manual-tests.md` §4.5 の項目を実機またはシミュレータで確認する。特に次の 3 点は自動テストで捕まえられない。

- 自施設プリセットを選んだとき、**出典の欄に名前が出ていない**こと
- 内蔵プリセットの線量分割が編集できないこと
- 書き出しの共有シートが開くこと

### A2: 公開リポジトリへの同期

`README.md` の「内蔵プリセットは線量分割 18 件」の記述に、自施設プリセットを登録できる旨を足すか判断する。

### A3: Codex レビュー

観点は次を含める。

- `PresetStoreModel` の保存が失敗したときの扱い。利用者が気づかないまま作業を続けられてしまわないか
- `importData` の合流処理で、既存を壊す経路が残っていないか
- `@Observable` と `@Environment` で共有する `PresetStoreModel` の同時更新
- Swift 6 の strict concurrency 下での `Sendable` 適合

---

## 完了の定義

- [ ] 自施設プリセットを追加・編集・削除でき、再起動後も残る
- [ ] 内蔵プリセットを非表示にでき、再起動後も残る
- [ ] 内蔵プリセットの値を編集する経路が存在しない
- [ ] 自施設プリセットに出典が帰属しない（`activeCitations` が空）
- [ ] 出典一覧に自施設節が出て「出典なし。利用者が登録」が明示される
- [ ] 出典が 3 段階で表示され、ガイドライン由来はオレンジにならない
- [ ] 書き出しと読み込みが往復し、読み込みで既存が消えない
- [ ] `en` がカタログに存在しない
- [ ] テストが全通過する
- [ ] CI がグリーン
