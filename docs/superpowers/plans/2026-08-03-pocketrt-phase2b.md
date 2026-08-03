# PocketRT Phase 2b Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** PocketRT に出典・教育コンテンツ、英語ローカライズ、SBRT 品質指標、3 ヶ月カレンダーの 4 機能を追加する。

**Architecture:** 既存構造を踏襲する。計算ロジックは `PocketRT/Core/` に純粋関数として置き、UI と ViewModel から独立させる。UI は 1 機能 = 1 ディレクトリ（`PocketRT/Features/<Name>/`）で、View + `@Observable` ViewModel の組。テストは Swift Testing で先に書き、検証根拠を必ず文献値・ガイドライン値・手計算に紐づける。

**Tech Stack:** Swift 6 / SwiftUI / iOS 18+ / Swift Testing / xcodegen（`.pbxproj` は直接編集しない）

## Global Constraints

以下は spec `2026-08-03-pocketrt-phase2b-design.md` から転記した、全タスクに暗黙に含まれる要件。

- **実装順序を守る**: 工程 1（出典）→ 2（ローカライズ基盤）→ 3（SBRT 指標）→ 4（カレンダー）→ 5（翻訳投入）。工程 2 を工程 3・4 より前に置くのは、新規 UI を最初から多言語構造の上に書くため
- **数値・引用を推測で埋めない**: 実装する数値と出典は `app/docs/data-sources.md` に検証済みのものだけを使う。台帳にない値を新たに書かない
- **プロジェクトファイルは xcodegen 経由**: `project.yml` を編集し `xcodegen generate` を実行する。`PocketRT.xcodeproj` を直接編集しない
- **計算ロジックは `Core/` の純粋関数**: UI・ViewModel から独立させ、`Core/` の関数は SwiftUI を import しない
- **テストを先に書く**: 各タスクは失敗するテスト → 実装 → 通過 の順で進める
- **1 機能 = 1 ディレクトリ**、他機能に依存させない
- **各機能は完成してからコミットする。並行着手しない**
- **既存 39 テストを壊さない**: 各タスクの完了条件は全テスト通過
- **新規タブは SBRT 品質指標の 1 つのみ**（計 5 タブ）。解説・免責は情報画面に置き、タブを増やさない
- **判定・出典表示には必ず出典を併記する**。判定は公表された表の参照であって推奨や指示ではない

### 開発コマンド

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodegen generate
xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20
```

---

## File Structure

### 新規作成

| パス | 責務 |
|---|---|
| `PocketRT/Core/Citation.swift` | 文献書誌情報の型 |
| `PocketRT/Core/Citations.swift` | プリセット 23 件ぶんの文献データ |
| `PocketRT/Core/PlanQualityIndices.swift` | SBRT 品質指標の計算（純粋関数） |
| `PocketRT/Core/ConformityCriteria.swift` | RTOG 判定表・線形補間・逸脱判定 |
| `PocketRT/Features/Reference/InfoView.swift` | 情報画面（解説・免責・出典一覧・バージョンの入口） |
| `PocketRT/Features/Reference/ReferenceView.swift` | 計算式の解説画面 |
| `PocketRT/Features/Reference/ReferenceContent.swift` | 解説文と式のデータ |
| `PocketRT/Features/Reference/CitationListView.swift` | プリセット出典一覧 |
| `PocketRT/Features/PlanQuality/PlanQualityView.swift` | SBRT 品質指標の画面 |
| `PocketRT/Features/PlanQuality/PlanQualityViewModel.swift` | 入力状態と検証 |
| `PocketRT/Features/Schedule/TreatmentCalendarView.swift` | 3 ヶ月カレンダー |
| `PocketRT/Shared/InfoToolbarButton.swift` | 各タブ共通の ⓘ ボタン |
| `PocketRT/Localizable.xcstrings` | String Catalog |
| `PocketRTTests/CitationTests.swift` | 出典データの整合性 |
| `PocketRTTests/PlanQualityIndicesTests.swift` | 指標計算 |
| `PocketRTTests/ConformityCriteriaTests.swift` | 判定表・補間・判定 |
| `PocketRTTests/MonthGridTests.swift` | 月グリッド生成 |
| `PocketRTTests/LocalizationTests.swift` | ローカライズ構造 |

### 変更

| パス | 変更内容 |
|---|---|
| `PocketRT/Core/Models.swift` | `PresetCategory` の id と表示名を分離、`FractionationPreset` に `citation` を追加し `site` を `LocalizedStringResource` 化、`MonthGrid` を追加 |
| `PocketRT/Core/Presets.swift` | 全プリセットに `citation` を紐づけ。**中心型肺の出典を JCOG0702 → JROSG10-1 に訂正** |
| `PocketRT/Core/ScheduleCalculator.swift` | `monthGrids(from:monthCount:calendar:)` を追加 |
| `PocketRT/Shared/PresetSheet.swift` | カテゴリ表示名を `displayName` に、出典表示を `citation.shortLabel` に |
| `PocketRT/PocketRTApp.swift` | 品質タブを追加（計 5 タブ） |
| `PocketRT/Features/*/[各]View.swift` | ツールバーに ⓘ ボタンを追加 |
| `PocketRT/Features/Schedule/ScheduleView.swift` | `Locale(identifier: "ja_JP")` 3 箇所を除去、カレンダーを組み込み |
| `PocketRT/Features/*/[各]ViewModel.swift` | エラー文字列を `String(localized:)` 化 |
| `project.yml` | `knownRegions` を追加 |

---

## Task 1: 文献データ型とプリセットへの紐づけ

> **⚠️ 実装後の修正（2026-08-03、fix round 1）**
> 本タスクのレビューで、`jcog0303_0909` が **2 つの別試験を 1 つの `Citation` に押し込んでおり、JCOG0303 の PMID/DOI がアプリ内のどこにも存在しない**という指摘を受けた（`shortLabel` は両方を示すのにリンク先は JCOG0909 のみ）。これは以下の Step 4・Step 5 の設計上の欠陥である。
>
> **修正内容（ユーザー承認済み）**: `jcog0303_0909` を `jcog0303` / `jcog0909` の 2 件に分割し、**`FractionationPreset.citation: Citation` を `citations: [Citation]` に変更**した。食道癌 60/30 は 2 件、他は 1 件の配列を持つ。表示は `shortLabel` を " / " で連結する。
>
> **以下の Step 4〜8 のコードは修正前のものである。**現在のソースが正。Task 2・11 の記述は修正後の型に更新済み。

**Files:**
- Create: `PocketRT/Core/Citation.swift`
- Create: `PocketRT/Core/Citations.swift`
- Modify: `PocketRT/Core/Models.swift`（`FractionationPreset` に `citation` を追加、`Hashable` を手書き化）
- Modify: `PocketRT/Core/Presets.swift`（全 23 件に `citation` を付与）
- Modify: `PocketRT/Shared/PresetSheet.swift:26`（`p.source` → `p.citation.shortLabel`）
- Test: `PocketRTTests/CitationTests.swift`

**Interfaces:**
- Produces: `Citation`（`id`/`shortLabel`/`authors`/`title`/`journal`/`year`/`pmid`/`doi`/`urlString`/`unsourcedNote`）、`Citations.all: [Citation]`、`Citations.byID(_:) -> Citation?`、`FractionationPreset.citation: Citation`

**出典データはすべて `app/docs/data-sources.md` に検証済みのものを使う。台帳にない文献を新たに書かないこと。**

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/CitationTests.swift` を作成:

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("Citation データ整合性")
struct CitationDataTests {

    @Test("全プリセットが citation を持つ")
    func allPresetsHaveCitation() {
        for p in FractionationPresets.all {
            #expect(!p.citation.shortLabel.isEmpty, "citation 未設定: \(p.regimenLabel)")
        }
    }

    @Test("citation は pmid / doi / unsourcedNote のいずれかを必ず持つ")
    func citationHasProvenance() {
        for c in Citations.all {
            let hasPrimary = (c.pmid != nil) || (c.doi != nil)
            let hasNote = c.unsourcedNote != nil
            #expect(hasPrimary || hasNote, "根拠なし: \(c.shortLabel)")
        }
    }

    @Test("Citation の id は一意")
    func citationIDsAreUnique() {
        let ids = Citations.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("中心型肺 60Gy/8Fr の出典は JROSG10-1（JCOG0702 ではない）")
    func centralLungCitationIsJROSG() {
        let p = FractionationPresets.all.first {
            $0.category == .sbrt && $0.fractions == 8 && $0.totalDose == 60.0
        }
        #expect(p != nil)
        #expect(p?.citation.id == "jrosg10_1")
        #expect(p?.citation.pmid == "28466183")
    }

    @Test("JCOG0702 はプリセットの出典として使われていない")
    func jcog0702NotUsed() {
        #expect(!FractionationPresets.all.contains { $0.citation.id == "jcog0702" })
    }

    @Test("unsourcedNote を持つ citation は pmid / doi を持たない")
    func unsourcedHasNoPrimary() {
        for c in Citations.all where c.unsourcedNote != nil {
            #expect(c.pmid == nil && c.doi == nil, "慣用扱いなのに一次文献がある: \(c.shortLabel)")
        }
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: コンパイルエラー（`Citation` / `Citations` が未定義）

- [ ] **Step 3: `Citation` 型を実装**

`PocketRT/Core/Citation.swift` を作成:

```swift
import Foundation

/// 一次文献の書誌情報。
///
/// `unsourcedNote` は、特定の一次文献を同定できなかったレジメンに用いる。
/// 推測で `pmid` / `doi` を埋めることは禁止する（app/docs/data-sources.md 参照）。
struct Citation: Identifiable, Hashable, Sendable {
    let id: String
    let shortLabel: String
    let authors: String
    let title: String
    let journal: String
    let year: Int
    let pmid: String?
    let doi: String?
    let urlString: String?
    let unsourcedNote: String?

    init(
        id: String,
        shortLabel: String,
        authors: String = "",
        title: String = "",
        journal: String = "",
        year: Int = 0,
        pmid: String? = nil,
        doi: String? = nil,
        urlString: String? = nil,
        unsourcedNote: String? = nil
    ) {
        self.id = id
        self.shortLabel = shortLabel
        self.authors = authors
        self.title = title
        self.journal = journal
        self.year = year
        self.pmid = pmid
        self.doi = doi
        self.urlString = urlString
        self.unsourcedNote = unsourcedNote
    }

    /// 一次文献が同定できているか
    var hasPrimarySource: Bool { pmid != nil || doi != nil }

    /// "Nagata Y, et al. Int J Radiat Oncol Biol Phys. 2015." 形式
    var formattedReference: String {
        guard hasPrimarySource else { return unsourcedNote ?? "" }
        return "\(authors) \(journal). \(year)."
    }

    /// PubMed / DOI の参照先
    var url: URL? {
        if let urlString { return URL(string: urlString) }
        if let pmid { return URL(string: "https://pubmed.ncbi.nlm.nih.gov/\(pmid)/") }
        if let doi { return URL(string: "https://doi.org/\(doi)") }
        return nil
    }
}
```

- [ ] **Step 4: 文献データを実装**

`PocketRT/Core/Citations.swift` を作成。**すべて `app/docs/data-sources.md` から転記した検証済みの値**:

```swift
import Foundation

enum Citations {

    // MARK: - 一次文献が同定できているもの

    static let chhip = Citation(
        id: "chhip", shortLabel: "CHHiP",
        authors: "Dearnaley D, Syndikus I, Mossop H, et al.",
        title: "Conventional versus hypofractionated high-dose intensity-modulated radiotherapy for prostate cancer: 5-year outcomes of the randomised, non-inferiority, phase 3 CHHiP trial.",
        journal: "Lancet Oncol", year: 2016,
        pmid: "27339115", doi: "10.1016/S1470-2045(16)30102-4")

    static let startB = Citation(
        id: "start_b", shortLabel: "START-B",
        authors: "START Trialists' Group; Bentzen SM, Agrawal RK, et al.",
        title: "The UK Standardisation of Breast Radiotherapy (START) Trial B of radiotherapy hypofractionation for treatment of early breast cancer: a randomised trial.",
        journal: "Lancet", year: 2008,
        pmid: "18355913", doi: "10.1016/S0140-6736(08)60348-7")

    static let fastForward = Citation(
        id: "fast_forward", shortLabel: "FAST-Forward",
        authors: "Murray Brunt A, Haviland JS, Wheatley DA, et al.",
        title: "Hypofractionated breast radiotherapy for 1 week versus 3 weeks (FAST-Forward): 5-year efficacy and late normal tissue effects results from a multicentre, non-inferiority, randomised, phase 3 trial.",
        journal: "Lancet", year: 2020,
        pmid: "32580883", doi: "10.1016/S0140-6736(20)30932-6")

    static let whelan = Citation(
        id: "whelan_ocog", shortLabel: "Whelan 2010 (OCOG)",
        authors: "Whelan TJ, Pignol JP, Levine MN, et al.",
        title: "Long-term results of hypofractionated radiation therapy for breast cancer.",
        journal: "N Engl J Med", year: 2010,
        pmid: "20147717", doi: "10.1056/NEJMoa0906260")

    static let jcog0403 = Citation(
        id: "jcog0403", shortLabel: "JCOG0403",
        authors: "Nagata Y, Hiraoka M, Shibata T, et al.",
        title: "Prospective trial of stereotactic body radiation therapy for both operable and inoperable T1N0M0 non-small cell lung cancer: Japan Clinical Oncology Group study JCOG0403.",
        journal: "Int J Radiat Oncol Biol Phys", year: 2015,
        pmid: "26581137", doi: "10.1016/j.ijrobp.2015.07.2278")

    /// 中心型肺 SBRT 60 Gy/8 Fr の出典。
    /// 初版は JCOG0702 と誤記していた。JCOG0702 は末梢型 T2・4 分割であり別物。
    /// JASTRO 放射線治療計画ガイドライン 2020 胸部章も JROSG10-1 を中枢型の推奨線量として挙げている。
    static let jrosg10_1 = Citation(
        id: "jrosg10_1", shortLabel: "JROSG10-1",
        authors: "Kimura T, Nagata Y, Harada H, et al.",
        title: "Phase I study of stereotactic body radiation therapy for centrally located stage IA non-small cell lung cancer (JROSG10-1).",
        journal: "Int J Clin Oncol", year: 2017,
        pmid: "28466183", doi: "10.1007/s10147-017-1125-y")

    static let jcog0303_0909 = Citation(
        id: "jcog0303_0909", shortLabel: "JCOG0303 / JCOG0909",
        authors: "Shinoda M, et al. (JCOG0303); Ito Y, et al. (JCOG0909)",
        title: "Randomized study of low-dose versus standard-dose chemoradiotherapy for unresectable esophageal squamous cell carcinoma (JCOG0303) / A single-arm confirmatory study of definitive chemoradiation therapy including salvage treatment for clinical stage II/III esophageal squamous cell carcinoma (JCOG0909).",
        journal: "Cancer Sci / Int J Radiat Oncol Biol Phys", year: 2022,
        pmid: "35932949", doi: "10.1016/j.ijrobp.2022.05.054")

    static let jlgk0901 = Citation(
        id: "jlgk0901", shortLabel: "JLGK0901",
        authors: "Yamamoto M, Serizawa T, Shuto T, et al.",
        title: "Stereotactic radiosurgery for patients with multiple brain metastases (JLGK0901): a multi-institutional prospective observational study.",
        journal: "Lancet Oncol", year: 2014,
        pmid: "24621620", doi: "10.1016/S1470-2045(14)70061-0")

    static let rtog9005 = Citation(
        id: "rtog_90_05", shortLabel: "RTOG 90-05",
        authors: "Shaw E, Scott C, Souhami L, et al.",
        title: "Single dose radiosurgical treatment of recurrent previously irradiated primary brain tumors and brain metastases: final report of RTOG protocol 90-05.",
        journal: "Int J Radiat Oncol Biol Phys", year: 2000,
        pmid: "10802351", doi: "10.1016/S0360-3016(99)00507-6")

    static let paceB = Citation(
        id: "pace_b", shortLabel: "PACE-B",
        authors: "van As N, Griffin C, Tree A, et al.",
        title: "Phase 3 Trial of Stereotactic Body Radiotherapy in Localized Prostate Cancer.",
        journal: "N Engl J Med", year: 2024,
        pmid: "39413377", doi: "10.1056/NEJMoa2403365")

    static let boneMetsMeta = Citation(
        id: "bone_mets_meta", shortLabel: "Rich/Chow 2018 メタ解析",
        authors: "Rich SE, Chow R, Raman S, et al.",
        title: "Update of the systematic review of palliative radiation therapy fractionation for bone metastases.",
        journal: "Radiother Oncol", year: 2018,
        pmid: "29397209", doi: "10.1016/j.radonc.2018.01.003")

    // MARK: - 書誌情報が未照合のもの（BL-3）

    static let nccnHeadNeck = Citation(
        id: "nccn_hn", shortLabel: "NCCN 頭頸部",
        unsourcedNote: "NCCN Guidelines（頭頸部）に基づく代表的レジメン。版の特定は未了")

    static let jastroProstate = Citation(
        id: "jastro_prostate", shortLabel: "JASTRO 前立腺癌GL",
        unsourcedNote: "JASTRO ガイドラインに基づく代表的レジメン。版の特定は未了")

    static let breastConventional = Citation(
        id: "breast_conventional", shortLabel: "従来標準",
        unsourcedNote: "乳房温存術後の従来標準分割。特定の一次文献に基づかない")

    static let stupp = Citation(
        id: "stupp", shortLabel: "Stupp レジメン",
        unsourcedNote: "Stupp レジメンに基づく。原著の書誌情報は未照合")

    static let bonePainTrial = Citation(
        id: "bone_pain_trial", shortLabel: "Bone Pain Trial",
        unsourcedNote: "Bone Pain Trial Working Party に基づく。原著の書誌情報は未照合")

    // MARK: - 慣用レジメン（BL-1・2026-08-03 決定）
    //
    // 単一の定義的試験を同定できなかった。推測で一次文献を付けない。
    // JASTRO 放射線治療計画ガイドラインを典拠とする案をバックログ BL-1 で検討する。

    static let conventionalRegimen = Citation(
        id: "conventional_regimen", shortLabel: "慣用レジメン",
        unsourcedNote: "広く用いられる慣用レジメン。特定の一次文献に基づかない")

    static let all: [Citation] = [
        chhip, startB, fastForward, whelan, jcog0403, jrosg10_1, jcog0303_0909,
        jlgk0901, rtog9005, paceB, boneMetsMeta,
        nccnHeadNeck, jastroProstate, breastConventional, stupp, bonePainTrial,
        conventionalRegimen
    ]

    static func byID(_ id: String) -> Citation? {
        all.first { $0.id == id }
    }
}
```

- [ ] **Step 5: `FractionationPreset` に `citation` を追加**

`PocketRT/Core/Models.swift` の `FractionationPreset` を差し替える。`source: String` は削除し `citation: Citation` にする。`Hashable` は `id` のみで手書きし、将来 `site` を `LocalizedStringResource` 化しても壊れないようにする:

```swift
/// 線量分割プリセット
struct FractionationPreset: Identifiable {
    let id: UUID
    let category: PresetCategory
    let site: String           // "頭頸部根治"
    let totalDose: Double
    let fractions: Int
    let recommendedAlphaBeta: Double
    let citation: Citation
    let note: String?

    init(
        id: UUID = UUID(),
        category: PresetCategory,
        site: String,
        totalDose: Double,
        fractions: Int,
        recommendedAlphaBeta: Double,
        citation: Citation,
        note: String? = nil
    ) {
        self.id = id
        self.category = category
        self.site = site
        self.totalDose = totalDose
        self.fractions = fractions
        self.recommendedAlphaBeta = recommendedAlphaBeta
        self.citation = citation
        self.note = note
    }

    /// 表示用: "60 Gy / 30 Fr"
    var regimenLabel: String {
        let doseStr = totalDose == totalDose.rounded() ? "\(Int(totalDose))" : String(format: "%.2f", totalDose)
        return "\(doseStr) Gy / \(fractions) Fr"
    }
}

extension FractionationPreset: Hashable {
    static func == (lhs: FractionationPreset, rhs: FractionationPreset) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
```

- [ ] **Step 6: 全プリセットに `citation` を付与**

`PocketRT/Core/Presets.swift` の `FractionationPresets.all` を差し替える。`source:` 引数を `citation:` に置き換える。**中心型肺は `Citations.jrosg10_1` を使い、`note` に処方点を明記する**:

```swift
enum FractionationPresets {
    static let all: [FractionationPreset] = [
        // 通常分割
        FractionationPreset(category: .conventional, site: "頭頸部根治",   totalDose: 70.0, fractions: 35, recommendedAlphaBeta: 10,  citation: Citations.nccnHeadNeck),
        FractionationPreset(category: .conventional, site: "前立腺癌根治", totalDose: 78.0, fractions: 39, recommendedAlphaBeta: 1.5, citation: Citations.jastroProstate),
        FractionationPreset(category: .conventional, site: "食道癌根治",   totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10,  citation: Citations.jcog0303_0909),
        FractionationPreset(category: .conventional, site: "乳癌温存術後", totalDose: 50.0, fractions: 25, recommendedAlphaBeta: 4,   citation: Citations.breastConventional),
        FractionationPreset(category: .conventional, site: "Glioblastoma", totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10, citation: Citations.stupp),

        // 中等度寡分割
        FractionationPreset(category: .hypofractionation, site: "前立腺癌中等度寡分割",   totalDose: 60.0,  fractions: 20, recommendedAlphaBeta: 1.5, citation: Citations.chhip),
        FractionationPreset(category: .hypofractionation, site: "乳癌寡分割 (START-B)",  totalDose: 40.05, fractions: 15, recommendedAlphaBeta: 4,   citation: Citations.startB),
        FractionationPreset(category: .hypofractionation, site: "乳癌寡分割 (Whelan)",   totalDose: 42.56, fractions: 16, recommendedAlphaBeta: 4,   citation: Citations.whelan),
        FractionationPreset(category: .hypofractionation, site: "乳癌超寡分割 (FAST-F)", totalDose: 26.0,  fractions: 5,  recommendedAlphaBeta: 4,   citation: Citations.fastForward),

        // SRT（頭蓋内）
        FractionationPreset(category: .srt, site: "脳転移 SRS 単発・標準",   totalDose: 20.0, fractions: 1, recommendedAlphaBeta: 10, citation: Citations.rtog9005),
        FractionationPreset(category: .srt, site: "脳転移 SRS 単発・高線量", totalDose: 24.0, fractions: 1, recommendedAlphaBeta: 10, citation: Citations.rtog9005),
        FractionationPreset(category: .srt, site: "脳転移 分割SRT 27/3",     totalDose: 27.0, fractions: 3, recommendedAlphaBeta: 10, citation: Citations.jlgk0901),
        FractionationPreset(category: .srt, site: "脳転移 分割SRT 30/5",     totalDose: 30.0, fractions: 5, recommendedAlphaBeta: 10, citation: Citations.conventionalRegimen),
        FractionationPreset(category: .srt, site: "聴神経腫瘍",             totalDose: 12.0, fractions: 1, recommendedAlphaBeta: 2,  citation: Citations.conventionalRegimen),

        // SBRT（体幹部）
        FractionationPreset(category: .sbrt, site: "早期肺癌 末梢", totalDose: 48.0,  fractions: 4, recommendedAlphaBeta: 10,  citation: Citations.jcog0403,
                            note: "アイソセンタ処方"),
        FractionationPreset(category: .sbrt, site: "早期肺癌 中心", totalDose: 60.0,  fractions: 8, recommendedAlphaBeta: 10,  citation: Citations.jrosg10_1,
                            note: "アイソセンタ処方。JROSG10-1 の推奨線量"),
        FractionationPreset(category: .sbrt, site: "肝SBRT",       totalDose: 40.0,  fractions: 5, recommendedAlphaBeta: 10,  citation: Citations.conventionalRegimen),
        FractionationPreset(category: .sbrt, site: "前立腺SBRT",    totalDose: 36.25, fractions: 5, recommendedAlphaBeta: 1.5, citation: Citations.paceB),
        FractionationPreset(category: .sbrt, site: "脊椎転移SBRT", totalDose: 24.0,  fractions: 2, recommendedAlphaBeta: 10,  citation: Citations.conventionalRegimen),

        // 緩和
        FractionationPreset(category: .palliative, site: "骨転移 シングル", totalDose:  8.0, fractions:  1, recommendedAlphaBeta: 10, citation: Citations.bonePainTrial),
        FractionationPreset(category: .palliative, site: "骨転移 中等回数", totalDose: 20.0, fractions:  5, recommendedAlphaBeta: 10, citation: Citations.boneMetsMeta),
        FractionationPreset(category: .palliative, site: "骨転移 マルチ",   totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citation: Citations.boneMetsMeta),
        FractionationPreset(category: .palliative, site: "全脳照射",       totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citation: Citations.conventionalRegimen)
    ]

    static func byCategory(_ cat: PresetCategory) -> [FractionationPreset] {
        all.filter { $0.category == cat }
    }
}
```

- [ ] **Step 7: `PresetSheet` の出典表示を更新**

`PocketRT/Shared/PresetSheet.swift:26` を差し替える:

```swift
                                    Text("出典: \(p.citation.shortLabel) / α/β \(String(format: "%.1f", p.recommendedAlphaBeta))")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                    if let note = p.note {
                                        Text(note)
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
```

- [ ] **Step 8: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（既存 39 + 新規 6 = 45 件）

- [ ] **Step 9: コミット**

```bash
git add PocketRT/Core/Citation.swift PocketRT/Core/Citations.swift \
        PocketRT/Core/Models.swift PocketRT/Core/Presets.swift \
        PocketRT/Shared/PresetSheet.swift PocketRTTests/CitationTests.swift
git commit -m "feat: プリセットに一次文献の書誌情報を紐づけ

中心型肺 60Gy/8Fr の出典を JCOG0702 から JROSG10-1 に訂正した。
JCOG0702 は末梢型 T2・4分割であり別物（app/docs/data-sources.md）。
出典を同定できないレジメンは unsourcedNote で明示し、推測による
引用は付けていない。"
```

---

## Task 2: 情報画面と各タブからの導線

**Files:**
- Create: `PocketRT/Features/Reference/InfoView.swift`
- Create: `PocketRT/Features/Reference/CitationListView.swift`
- Create: `PocketRT/Shared/InfoToolbarButton.swift`
- Modify: `PocketRT/Shared/DisclaimerView.swift`（本文を再利用可能に分離）
- Modify: `PocketRT/Features/SimpleCalc/SimpleCalcView.swift`、`MultiCourse/MultiCourseView.swift`、`OARConversion/OARConversionView.swift`、`Schedule/ScheduleView.swift`（ツールバーに ⓘ）

**Interfaces:**
- Consumes: `Citations.all`, `FractionationPresets.all`（Task 1）
- Produces: `InfoView`, `DisclaimerBody`（免責本文のみの View）, `InfoToolbarButton`

**現状 `DisclaimerView` は初回起動時の `fullScreenCover` でしか表示されず、一度同意すると二度と開けない（`PocketRTApp.swift:5, 21-30`）。本文を `DisclaimerBody` として切り出し、情報画面から再表示できるようにする。**

- [ ] **Step 1: 免責本文を再利用可能に切り出す**

`PocketRT/Shared/DisclaimerView.swift` を差し替える。本文を `DisclaimerBody` に切り出し、`DisclaimerView` は同意ボタン付きのラッパにする:

```swift
import SwiftUI

/// 免責事項の本文のみ。初回同意画面と情報画面の両方から使う。
struct DisclaimerBody: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("本アプリは放射線治療領域の生物学的等価線量(BED/EQD2)などの計算を補助する**教育・参考目的**のツールです。")
            Text("計算結果は臨床判断を直接行うものではなく、最終的な治療方針は必ず以下によって決定してください：")
            VStack(alignment: .leading, spacing: 6) {
                Text("• 施設のプロトコル")
                Text("• 最新のガイドライン（JASTRO, NCCN, ESTRO 等）")
                Text("• 担当医師・物理士の判断")
            }
            .padding(.leading, 8)
            Text("収録された線量分割プリセットは代表例の参考表示であり、最新エビデンス・施設プロトコルとの照合を行ってください。")
            Text("本アプリの使用により生じたいかなる結果についても、開発者は責任を負いません。")
        }
        .font(.body)
    }
}

struct DisclaimerView: View {
    @Binding var hasAccepted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("ご利用にあたって")
                .font(.title2.bold())

            ScrollView { DisclaimerBody() }

            Button {
                hasAccepted = true
            } label: {
                Text("同意して開始")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }
}
```

- [ ] **Step 2: 出典一覧画面を実装**

`PocketRT/Features/Reference/CitationListView.swift` を作成:

```swift
import SwiftUI

struct CitationListView: View {
    var body: some View {
        List {
            ForEach(PresetCategory.allCases) { cat in
                Section(cat.rawValue) {
                    ForEach(FractionationPresets.byCategory(cat)) { p in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(p.site)
                                Spacer()
                                Text(p.regimenLabel)
                                    .font(.callout.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            // 1 つのレジメンが複数の試験に依拠することがある
                            // （例: 食道癌 60/30 は JCOG0303 と JCOG0909）。
                            // それぞれに書誌情報とリンクを出す。
                            ForEach(p.citations) { c in
                                CitationRow(citation: c)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("プリセットの出典")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 文献 1 件の表示。一次文献がある場合は書誌情報とリンク、
/// ない場合は慣用レジメンである旨を出す。
struct CitationRow: View {
    let citation: Citation

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if citation.hasPrimarySource {
                Text(citation.shortLabel)
                    .font(.caption.bold())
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
            } else {
                Text(citation.shortLabel)
                    .font(.caption.bold())
                Text(citation.unsourcedNote ?? "")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }
}
```

- [ ] **Step 3: 情報画面を実装**

`PocketRT/Features/Reference/InfoView.swift` を作成:

```swift
import SwiftUI

struct InfoView: View {
    @Environment(\.dismiss) private var dismiss

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("計算の根拠") {
                    NavigationLink("計算式と α/β の解説") { ReferenceView() }
                    NavigationLink("プリセットの出典") { CitationListView() }
                }
                Section("ご利用にあたって") {
                    NavigationLink("免責事項") {
                        ScrollView { DisclaimerBody().padding() }
                            .navigationTitle("免責事項")
                            .navigationBarTitleDisplayMode(.inline)
                    }
                    Link("プライバシーポリシー",
                         destination: URL(string: "https://yhi264.github.io/pocketrt/")!)
                }
                Section("このアプリについて") {
                    HStack {
                        Text("バージョン")
                        Spacer()
                        Text(versionText)
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("情報")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}
```

- [ ] **Step 4: 共通ツールバーボタンを実装**

`PocketRT/Shared/InfoToolbarButton.swift` を作成:

```swift
import SwiftUI

/// 各タブのツールバーに置く ⓘ ボタン。タップで情報画面をシート表示する。
struct InfoToolbarButton: ViewModifier {
    @State private var showInfo = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showInfo = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("情報")
                }
            }
            .sheet(isPresented: $showInfo) { InfoView() }
    }
}

extension View {
    func infoToolbarButton() -> some View { modifier(InfoToolbarButton()) }
}
```

- [ ] **Step 5: 4 つのタブに導線を追加**

`SimpleCalcView.swift`、`MultiCourseView.swift`、`OARConversionView.swift`、`ScheduleView.swift` の各 `NavigationStack { ... }` の閉じ括弧の直後（`.navigationTitle(...)` などの既存 modifier と同じ階層）に `.infoToolbarButton()` を追加する。

`ScheduleView.swift` については、`body` の外側の `NavigationStack`（`ScheduleView.swift:25`）にのみ付ける。`ScheduleView.swift:213` の `NavigationStack` は override 追加シート内のものなので付けない。

- [ ] **Step 6: ビルドと既存テストの確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（45 件、件数は Task 1 から変わらない）

- [ ] **Step 7: コミット**

```bash
git add PocketRT/Features/Reference PocketRT/Shared/InfoToolbarButton.swift \
        PocketRT/Shared/DisclaimerView.swift PocketRT/Features
git commit -m "feat: 情報画面を新設し各タブから ⓘ で開けるようにした

免責事項は初回同意時にしか表示できなかったため、本文を DisclaimerBody
として切り出し情報画面から再表示できるようにした（配布トラックの G2 項目）。
プリセットの出典一覧も情報画面に含めた。"
```

---

## Task 3: 計算式の解説画面

> **⚠️ 実装状況（2026-08-03）: Task 2 と同時に実装済み（commit `96e9288`）**
>
> **計画の欠陥**: Task 2 の `InfoView` は `ReferenceView` へ `NavigationLink` するため、**Task 2 は Task 3 なしにコンパイルできない**。タスク分割時にこの依存を見落としていた。
>
> Task 2 の実装者が本タスクの Step 1・2（`ReferenceContent.swift`・`ReferenceView.swift`）を逐語実装し、同一コミットに含めた。レビューは Task 2 と合同で実施した。
>
> **教訓**: 新規画面へ遷移する導線を作るタスクは、その遷移先を作るタスクと同一タスクにするか、遷移先を先に置くこと。

**Files:**
- Create: `PocketRT/Features/Reference/ReferenceContent.swift`
- Create: `PocketRT/Features/Reference/ReferenceView.swift`

**Interfaces:**
- Consumes: `AlphaBetaPresets.all`
- Produces: `ReferenceView`（Task 2 の `InfoView` から `NavigationLink` で開かれる）、`ReferenceSection`, `ReferenceContent.sections`

**β App Review Guideline 1.4.1（計算根拠の明示）への対応がこの画面の主目的。** SBRT 指標の節は Task 6・7 の実装と数式を一致させる。

- [ ] **Step 1: 解説データを実装**

`PocketRT/Features/Reference/ReferenceContent.swift` を作成:

```swift
import Foundation

struct ReferenceSection: Identifiable {
    let id: String
    let title: String
    /// 数式（等幅で表示する）
    let formula: String?
    let body: String
}

enum ReferenceContent {
    static let sections: [ReferenceSection] = [
        ReferenceSection(
            id: "bed", title: "BED（生物学的等価線量）",
            formula: "BED = n · d · (1 + d / (α/β))",
            body: """
            n は分割回数、d は 1 回線量（= 総線量 ÷ n）、α/β は組織固有のパラメータです。
            Linear-Quadratic モデルに基づき、分割の違いを揃えて比較するための指標です。
            """),

        ReferenceSection(
            id: "eqd2", title: "EQD2（2 Gy 等価線量）",
            formula: "EQD2 = BED / (1 + 2 / (α/β))",
            body: """
            BED を「1 回 2 Gy の通常分割で照射した場合の総線量」に換算した値です。
            臨床で慣用される線量感覚に近いため、BED より解釈しやすい場面があります。
            """),

        ReferenceSection(
            id: "oar", title: "OAR 制約換算",
            formula: "d' = (α/β)/2 · [ -1 + √(1 + 4·BED / (n'·(α/β))) ]",
            body: """
            元の制約（総線量・分割数）から BED を求め、それと等しい BED になる別の分割を逆算します。
            分割数を指定した場合は上式で 1 回線量 d' を解きます。
            1 回線量を指定した場合は n' = BED / (d'·(1 + d'/(α/β))) を計算し、整数に丸めます。
            """),

        ReferenceSection(
            id: "alphabeta", title: "α/β 値について",
            formula: nil,
            body: """
            本アプリが収録する α/β は代表的な参考値です。文献により幅があり、
            同じ組織でも報告値は一致しません。施設のプロトコルと照合してください。

            腫瘍（一般）10 Gy / 前立腺癌 1.5 Gy / 乳癌 4 Gy /
            晩期反応組織（一般）3 Gy / 脊髄 2 Gy / 脳幹 2 Gy /
            皮膚（急性）10 Gy / 皮膚（晩期）3 Gy
            """),

        ReferenceSection(
            id: "ci", title: "適合性指数（CI）",
            formula: "CI(RTOG) = PIV / TV\nCI(Paddick) = TV_PIV² / (TV × PIV)",
            body: """
            TV は標的体積（PTV）、PIV は処方線量以上を受ける全体積、
            TV_PIV は PTV のうち処方線量以上を受ける体積です。
            RTOG 型は標的外への広がりを区別できませんが、Paddick 型は
            標的の被覆不足と標的外への漏れの両方を反映します。
            """),

        ReferenceSection(
            id: "hi", title: "均一性指数（HI）",
            formula: "HI(RTOG) = Dmax / Rx\nHI(ICRU-83) = (D2% − D98%) / D50%",
            body: """
            Rx は処方線量、Dmax は最大線量、Dx% は標的の x% が受ける線量です。
            RTOG 型は値が大きいほど不均一、ICRU-83 型は 0 に近いほど均一です。
            SBRT では意図的に標的内を不均一にするため、値が大きいことが
            ただちに問題を意味するわけではありません。
            """),

        ReferenceSection(
            id: "falloff", title: "線量勾配（R50%・D2cm・GI）",
            formula: "R50% = V50%Rx / TV\nGI(Paddick) = V50%Rx / PIV\nD2cm = (PTV から 2 cm 外側の最大線量) / Rx × 100",
            body: """
            V50%Rx は処方線量の 50% 以上を受ける体積です。
            いずれも標的の外側で線量がどれだけ速く落ちるかを表し、
            値が小さいほど勾配が急です。

            R50% と D2cm は RTOG 0813 / 0915 が PTV 体積ごとの許容値を定めています。
            本アプリの逸脱判定はその表を参照するもので、推奨や指示ではありません。
            """),

        ReferenceSection(
            id: "limits", title: "本アプリが扱わないこと",
            formula: nil,
            body: """
            ・LQ モデルは 1 回線量が大きい領域（SBRT / SRS）での妥当性が議論されています。
              高線量域の計算結果は幅を持って解釈してください。

            ・治療中断・治療期間（OTT）の延長に対する生物学的補正は実装していません。
              治療期間延長が転帰を悪化させること自体は支持されていますが、
              その悪化量を係数で定量できるか、そして補正によって回収できるかは
              別の問題であり、後者を支持する臨床エビデンスは確認できませんでした。
              中断が生じた場合は、施設のプロトコルと成書に従ってください。

            ・分割内の中断（照射中の数十分の中断）は亜致死損傷回復の問題であり、
              治療期間の問題とは別のモデルです。本アプリはいずれも扱いません。
            """)
    ]
}
```

- [ ] **Step 2: 解説画面を実装**

`PocketRT/Features/Reference/ReferenceView.swift` を作成:

```swift
import SwiftUI

struct ReferenceView: View {
    var body: some View {
        List {
            ForEach(ReferenceContent.sections) { section in
                Section(section.title) {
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
                }
            }
        }
        .navigationTitle("計算式と α/β")
        .navigationBarTitleDisplayMode(.inline)
    }
}
```

- [ ] **Step 3: ビルドと既存テストの確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（45 件）

- [ ] **Step 4: コミット**

```bash
git add PocketRT/Features/Reference/ReferenceContent.swift PocketRT/Features/Reference/ReferenceView.swift
git commit -m "feat: 計算式と α/β の解説画面を追加

β App Review Guideline 1.4.1（計算根拠の明示）への対応。
LQ モデルの限界と、治療中断補正を実装していない理由も明記した。"
```

---

## Task 4: PresetCategory の id と表示名の分離

**Files:**
- Modify: `PocketRT/Core/Models.swift:51-58`
- Modify: `PocketRT/Shared/PresetSheet.swift:11`（`cat.rawValue` → `cat.displayName`）
- Modify: `PocketRT/Features/Reference/CitationListView.swift`（同上）
- Test: `PocketRTTests/LocalizationTests.swift`

**Interfaces:**
- Produces: `PresetCategory.displayName: String`、`PresetCategory.id: String`（言語非依存の安定キー）

**現在 `PresetCategory` は rawValue が表示名（"中等度寡分割"）と `id` を兼ねている。ローカライズすると `id` が言語設定で変わってしまうため分離する。**

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/LocalizationTests.swift` を作成:

```swift
import Testing
@testable import PocketRT

@Suite("ローカライズ構造")
struct LocalizationStructureTests {

    @Test("PresetCategory の id は ASCII の安定キー（表示名ではない）")
    func categoryIDsAreStableKeys() {
        let ids = PresetCategory.allCases.map(\.id)
        #expect(ids == ["conventional", "hypofractionation", "srt", "sbrt", "palliative"])
        for id in ids {
            #expect(id.allSatisfy { $0.isASCII }, "id に非 ASCII 文字: \(id)")
        }
    }

    @Test("PresetCategory の displayName は id と異なる")
    func displayNameIsSeparateFromID() {
        for cat in PresetCategory.allCases {
            #expect(cat.displayName != cat.id)
            #expect(!cat.displayName.isEmpty)
        }
    }

    @Test("全カテゴリにプリセットが存在する")
    func everyCategoryHasPresets() {
        for cat in PresetCategory.allCases {
            #expect(!FractionationPresets.byCategory(cat).isEmpty, "空のカテゴリ: \(cat.id)")
        }
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: FAIL（`id` が "通常分割" 等の日本語を返す）

- [ ] **Step 3: `PresetCategory` を書き換える**

`PocketRT/Core/Models.swift:51-58` を差し替える:

```swift
/// 線量分割プリセットのカテゴリ
///
/// rawValue は**言語非依存の安定キー**。表示名は `displayName` を使う。
/// rawValue を表示に使うと、ローカライズ時に id が言語設定で変わってしまう。
enum PresetCategory: String, CaseIterable, Identifiable, Sendable {
    case conventional
    case hypofractionation
    case srt
    case sbrt
    case palliative

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .conventional:      String(localized: "通常分割")
        case .hypofractionation: String(localized: "中等度寡分割")
        case .srt:               String(localized: "SRT（頭蓋内）")
        case .sbrt:              String(localized: "SBRT（体幹部）")
        case .palliative:        String(localized: "緩和")
        }
    }
}
```

- [ ] **Step 4: 呼び出し側を更新**

`PocketRT/Shared/PresetSheet.swift:11` の `Section(cat.rawValue)` を `Section(cat.displayName)` に変更する。
`PocketRT/Features/Reference/CitationListView.swift` の `Section(cat.rawValue)` も同様に変更する。

- [ ] **Step 5: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（48 件）

- [ ] **Step 6: コミット**

```bash
git add PocketRT/Core/Models.swift PocketRT/Shared/PresetSheet.swift \
        PocketRT/Features/Reference/CitationListView.swift PocketRTTests/LocalizationTests.swift
git commit -m "refactor: PresetCategory の安定キーと表示名を分離

rawValue が表示名と id を兼ねていたため、ローカライズすると id が
言語設定で変わってしまう構造だった。"
```

---

## Task 5: String Catalog の導入とロケール依存の除去

**Files:**
- Create: `PocketRT/Localizable.xcstrings`
- Modify: `project.yml`（`options` に `knownRegions`）
- Modify: `PocketRT/Features/Schedule/ScheduleView.swift:11-22, 55`（`Locale(identifier: "ja_JP")` 3 箇所）
- Modify: `PocketRT/Features/SimpleCalc/SimpleCalcViewModel.swift`、`MultiCourse/MultiCourseViewModel.swift`、`OARConversion/OARConversionViewModel.swift`、`Schedule/ScheduleViewModel.swift:30-37`（エラー文字列）

**Interfaces:**
- Produces: String Catalog による自動抽出の基盤。以降のタスクで書く UI 文字列はこの構造の上に乗る

**この段階では日本語のみを入れる。英語列は Task 11 で埋める。**

SwiftUI の `Text("計算")` のような文字列リテラルは String Catalog がビルド時に自動抽出するため、ソースをキーに書き換える必要はない。**自動抽出されないのは ViewModel が返す `String` 型のエラーメッセージ**であり、そこだけ `String(localized:)` を明示する。

- [ ] **Step 1: String Catalog を作成**

`PocketRT/Localizable.xcstrings` を作成（Xcode がビルド時に文字列を追記する）:

```json
{
  "sourceLanguage" : "ja",
  "strings" : {

  },
  "version" : "1.0"
}
```

- [ ] **Step 2: `project.yml` に既知ロケールを追加**

`project.yml` の `options` に `knownRegions` を追加する（`developmentLanguage: ja` は設定済み）:

```yaml
options:
  bundleIdPrefix: jp.yoshiki
  deploymentTarget:
    iOS: "18.0"
  developmentLanguage: ja
  knownRegions: [ja, en, Base]
```

- [ ] **Step 3: `ScheduleView` の**表示用**ロケール固定を除去（`Core` のものは残す）**

> **⚠️ 最重要**: `ja_JP` の指定はリポジトリ内に **5 箇所**あり、**うち 1 箇所は絶対に削除してはならない。**
>
> | 箇所 | 用途 | 対応 |
> |---|---|---|
> | **`PocketRT/Core/ScheduleCalculator.swift:55`** | **`Calendar.jstGregorian` の定義**。祝日データとスケジュール計算が日本の暦・タイムゾーンを前提とすることの根拠 | **絶対に触らない。** 削除するとスケジュール計算が利用者の地域設定で変わり、既存テストが壊れる |
> | `ScheduleView.swift:14` | 表示用 `DateFormatter` | 除去 |
> | `ScheduleView.swift:20` | 表示用 `DateFormatter` | 除去 |
> | `ScheduleView.swift:56` | `DatePicker`（開始日）の表示ロケール | 除去 |
> | `ScheduleView.swift:217` | `DatePicker`（個別日追加シート内）の表示ロケール | 除去 |
>
> **英語化するのは「表示」であって「暦の計算基準」ではない。** 日本の祝日を収録したアプリが、利用者の言語設定によって週の начало や暦体系を変えるのは誤りである。

`PocketRT/Features/Schedule/ScheduleView.swift:11-22` の 2 つの `DateFormatter` を差し替える。`dateFormat` による固定書式は `setLocalizedDateFormatFromTemplate` にし、`locale` の固定は削除する:

```swift
    private let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("Md E")
        return f
    }()
    private let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("yMMMd E")
        return f
    }()
```

`ScheduleView.swift:56` と `ScheduleView.swift:217` から `.environment(\.locale, Locale(identifier: "ja_JP"))` の行を削除する（2 箇所とも）。

完了後の確認:

```bash
grep -rn 'ja_JP' PocketRT/
```

Expected: `PocketRT/Core/ScheduleCalculator.swift:55` の 1 件のみが残る。

- [ ] **Step 4: ViewModel のエラー文字列を `String(localized:)` にする**

`PocketRT/Features/Schedule/ScheduleViewModel.swift:30-37` を差し替える:

```swift
    var totalDoseError: String? {
        guard let v = totalDose else {
            return totalDoseText.isEmpty ? nil : String(localized: "数値を入力")
        }
        return (0.1...200).contains(v) ? nil : String(localized: "0.1〜200 Gy")
    }
    var fractionsError: String? {
        guard let v = fractions else {
            return fractionsText.isEmpty ? nil : String(localized: "整数を入力")
        }
        return (1...99).contains(v) ? nil : String(localized: "1〜99 Fr")
    }
```

残る ViewModel も同様にする。**対象は全 12 箇所で、以下が全部である**（リテラルの内容は変更しない）。

| ファイル | 行 | 対象リテラル | 備考 |
|---|---|---|---|
| `SimpleCalcViewModel.swift` | 14 | `"数値を入力"` | |
| | 18 | `"整数を入力"` | |
| | 22 | `"数値を入力"` | |
| `OARConversionViewModel.swift` | 24 | `"数値を入力"` | |
| | 28 | `"整数を入力"` | |
| | 32 | `"数値を入力"` | |
| | 39 | `"整数を入力"` | |
| | 42 | `"数値を入力"` | |
| `ScheduleViewModel.swift` | 31 | `"数値を入力"` | Step 4 冒頭で差し替え済み |
| | 35 | `"整数を入力"` | 同上 |
| | **110** | **`"個別休止"`** | **`restReason()` 内。休止理由として UI に出る** |
| | **113** | **`"日曜"` / `"土曜"`** | **同上。1 行に 2 リテラル** |
| `MultiCourseViewModel.swift` | — | 該当なし（grep 済み） | 変更不要 |

`ScheduleViewModel.swift:107-115` の `restReason()` は次のようにする:

```swift
    private func restReason(date: Date) -> String {
        let cal = Calendar.jstGregorian
        let key = DateKey(from: date, calendar: cal)
        if overrideOff.contains(key) { return String(localized: "個別休止") }
        if let name = holidays.holidayName(date), !includeHolidays { return name }
        let wd = cal.component(.weekday, from: date)
        if (wd == 1 || wd == 7) {
            return wd == 1 ? String(localized: "日曜") : String(localized: "土曜")
        }
        return "—"
    }
```

> **注**: 元の実装は `(wd == 1 || wd == 7) && !includeWeekends` という条件だった。**`&& !includeWeekends` を落とさないこと。**上記は可読性のために条件を分けて書いてあるが、`includeWeekends` が true のときに土日を休止扱いしない挙動を変えてはならない。実装時は元の条件をそのまま保ち、リテラルだけを包むこと。
>
> `holidays.holidayName(date)` が返す祝日名はデータ由来（内閣府 syukujitsu.csv 準拠）であり、**UI リテラルではないので `String(localized:)` で包まない。** 祝日名の英語化は本タスクの範囲外。

確認コマンド:

```bash
grep -rn '"[ぁ-んァ-ヶ一-龠]' PocketRT/Features/*/[A-Za-z]*ViewModel.swift | grep -v 'String(localized:'
```

Expected: 出力なし（すべて `String(localized:)` で包まれている）

- [ ] **Step 5: 既存テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（48 件）

`ScheduleViewModelTests` は `Calendar.jstGregorian` を使っておりロケール変更の影響を受けないため、日付関連のテストは通り続けるはず。落ちた場合はテストがロケールに依存していたことになるので、テスト側を `Calendar.jstGregorian` 基準に修正する。

- [ ] **Step 6: コミット**

```bash
git add project.yml PocketRT/Localizable.xcstrings PocketRT/Features
git commit -m "refactor: String Catalog を導入しロケール固定を除去

英語ローカライズの基盤整備。この段階では日本語のみで、英語列は
新規 UI の実装後にまとめて投入する。ja_JP 固定の DateFormatter 3 箇所を
システムロケール追従に変更し、自動抽出されない ViewModel のエラー文字列を
String(localized:) にした。"
```

---

## Task 6: SBRT 品質指標の計算

**Files:**
- Create: `PocketRT/Core/PlanQualityIndices.swift`
- Test: `PocketRTTests/PlanQualityIndicesTests.swift`

**Interfaces:**
- Produces: `PlanQualityIndices`（各指標の static 関数、すべて `Double?` を返す）、`PlanQualityIssue`、`PlanQualityIndices.issues(...)`

**必要な入力が揃わない指標は `nil` を返す。0 として計算しない。**

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/PlanQualityIndicesTests.swift` を作成。golden value はすべて手計算:

```swift
import Testing
@testable import PocketRT

@Suite("PlanQualityIndices 指標計算")
struct PlanQualityIndicesTests {

    // TV=20.0, PIV=24.0, TV_PIV=18.0, V50%=90.0, Rx=48.0,
    // Dmax=60.0, D2%=52.0, D98%=45.0, D50%=48.0, D2cm=24.0 を共通の例とする

    @Test("CI(RTOG) = PIV/TV = 24.0/20.0 = 1.2")
    func ciRTOG() {
        let ci = PlanQualityIndices.conformityIndexRTOG(piv: 24.0, tv: 20.0)
        #expect(ci != nil)
        #expect(abs(ci! - 1.2) < 0.0001)
    }

    @Test("CI(Paddick) = TV_PIV²/(TV·PIV) = 324/480 = 0.675")
    func ciPaddick() {
        let ci = PlanQualityIndices.conformityIndexPaddick(tvPIV: 18.0, tv: 20.0, piv: 24.0)
        #expect(ci != nil)
        #expect(abs(ci! - 0.675) < 0.0001)
    }

    @Test("HI(RTOG) = Dmax/Rx = 60.0/48.0 = 1.25")
    func hiRTOG() {
        let hi = PlanQualityIndices.homogeneityIndexRTOG(maxDose: 60.0, prescriptionDose: 48.0)
        #expect(hi != nil)
        #expect(abs(hi! - 1.25) < 0.0001)
    }

    @Test("HI(ICRU-83) = (D2%−D98%)/D50% = (52−45)/48 = 0.145833")
    func hiICRU83() {
        let hi = PlanQualityIndices.homogeneityIndexICRU83(d2: 52.0, d98: 45.0, d50: 48.0)
        #expect(hi != nil)
        #expect(abs(hi! - 7.0 / 48.0) < 0.0001)
    }

    @Test("R50% = V50%/TV = 90.0/20.0 = 4.5")
    func r50() {
        let r = PlanQualityIndices.r50(v50: 90.0, tv: 20.0)
        #expect(r != nil)
        #expect(abs(r! - 4.5) < 0.0001)
    }

    @Test("GI(Paddick) = V50%/PIV = 90.0/24.0 = 3.75")
    func giPaddick() {
        let gi = PlanQualityIndices.gradientIndexPaddick(v50: 90.0, piv: 24.0)
        #expect(gi != nil)
        #expect(abs(gi! - 3.75) < 0.0001)
    }

    @Test("D2cm(%) = 24.0/48.0 × 100 = 50.0")
    func d2cmPercent() {
        let d = PlanQualityIndices.d2cmPercent(d2cmDose: 24.0, prescriptionDose: 48.0)
        #expect(d != nil)
        #expect(abs(d! - 50.0) < 0.0001)
    }

    @Test("0 や負の分母では nil を返す（0 として計算しない）")
    func guardsAgainstZeroDenominator() {
        #expect(PlanQualityIndices.conformityIndexRTOG(piv: 24.0, tv: 0) == nil)
        #expect(PlanQualityIndices.conformityIndexRTOG(piv: 24.0, tv: -1.0) == nil)
        #expect(PlanQualityIndices.homogeneityIndexICRU83(d2: 52.0, d98: 45.0, d50: 0) == nil)
        #expect(PlanQualityIndices.r50(v50: 90.0, tv: 0) == nil)
        #expect(PlanQualityIndices.d2cmPercent(d2cmDose: 24.0, prescriptionDose: 0) == nil)
    }
}

@Suite("PlanQualityIndices 矛盾入力の検出")
struct PlanQualityValidationTests {

    @Test("整合した入力では問題を検出しない")
    func consistentInputHasNoIssues() {
        let issues = PlanQualityIndices.issues(
            tv: 20.0, piv: 24.0, tvPIV: 18.0, v50: 90.0,
            d2: 52.0, d98: 45.0, d50: 48.0)
        #expect(issues.isEmpty)
    }

    @Test("TV_PIV > TV は矛盾（PTV 内の部分体積が PTV を超えられない）")
    func tvPIVExceedsTV() {
        let issues = PlanQualityIndices.issues(
            tv: 20.0, piv: 24.0, tvPIV: 21.0, v50: 90.0,
            d2: nil, d98: nil, d50: nil)
        #expect(issues.contains(.tvPIVExceedsTV))
    }

    @Test("TV_PIV > PIV は矛盾（処方等線量体積の部分集合であるべき）")
    func tvPIVExceedsPIV() {
        let issues = PlanQualityIndices.issues(
            tv: 30.0, piv: 20.0, tvPIV: 25.0, v50: 90.0,
            d2: nil, d98: nil, d50: nil)
        #expect(issues.contains(.tvPIVExceedsPIV))
    }

    @Test("D98% > D2% は矛盾")
    func d98ExceedsD2() {
        let issues = PlanQualityIndices.issues(
            tv: nil, piv: nil, tvPIV: nil, v50: nil,
            d2: 45.0, d98: 52.0, d50: 48.0)
        #expect(issues.contains(.d98ExceedsD2))
    }

    @Test("D50% が D98%〜D2% の範囲外は矛盾")
    func d50OutOfRange() {
        let issues = PlanQualityIndices.issues(
            tv: nil, piv: nil, tvPIV: nil, v50: nil,
            d2: 52.0, d98: 45.0, d50: 60.0)
        #expect(issues.contains(.d50OutOfRange))
    }

    @Test("V50% < PIV は矛盾（50% 等線量体積は処方等線量体積を含む）")
    func v50LessThanPIV() {
        let issues = PlanQualityIndices.issues(
            tv: 20.0, piv: 24.0, tvPIV: 18.0, v50: 20.0,
            d2: nil, d98: nil, d50: nil)
        #expect(issues.contains(.v50LessThanPIV))
    }

    @Test("未入力（nil）の項目については矛盾を報告しない")
    func nilInputsProduceNoIssues() {
        let issues = PlanQualityIndices.issues(
            tv: nil, piv: nil, tvPIV: nil, v50: nil,
            d2: nil, d98: nil, d50: nil)
        #expect(issues.isEmpty)
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: コンパイルエラー（`PlanQualityIndices` が未定義）

- [ ] **Step 3: 指標計算を実装**

`PocketRT/Core/PlanQualityIndices.swift` を作成:

```swift
import Foundation

/// 入力の物理的な矛盾
enum PlanQualityIssue: String, CaseIterable, Sendable {
    case tvPIVExceedsTV
    case tvPIVExceedsPIV
    case d98ExceedsD2
    case d50OutOfRange
    case v50LessThanPIV

    var message: String {
        switch self {
        case .tvPIVExceedsTV:
            String(localized: "PTV 内で処方線量以上の体積が PTV 体積を超えています")
        case .tvPIVExceedsPIV:
            String(localized: "PTV 内で処方線量以上の体積が処方等線量体積を超えています")
        case .d98ExceedsD2:
            String(localized: "D98% が D2% を超えています")
        case .d50OutOfRange:
            String(localized: "D50% が D98%〜D2% の範囲外です")
        case .v50LessThanPIV:
            String(localized: "50% 等線量体積が処方等線量体積より小さくなっています")
        }
    }
}

/// SBRT / SRS のプラン品質指標。
///
/// 必要な入力が揃わない指標は `nil` を返す。0 として計算しない。
/// 定義は複数あるため、呼び出し側は必ず定義名を併記して表示すること。
enum PlanQualityIndices {

    /// CI(RTOG) = PIV / TV
    static func conformityIndexRTOG(piv: Double, tv: Double) -> Double? {
        guard piv > 0, tv > 0 else { return nil }
        return piv / tv
    }

    /// CI(Paddick) = TV_PIV² / (TV × PIV)
    static func conformityIndexPaddick(tvPIV: Double, tv: Double, piv: Double) -> Double? {
        guard tvPIV >= 0, tv > 0, piv > 0 else { return nil }
        return (tvPIV * tvPIV) / (tv * piv)
    }

    /// HI(RTOG) = Dmax / Rx
    static func homogeneityIndexRTOG(maxDose: Double, prescriptionDose rx: Double) -> Double? {
        guard maxDose > 0, rx > 0 else { return nil }
        return maxDose / rx
    }

    /// HI(ICRU-83) = (D2% − D98%) / D50%
    static func homogeneityIndexICRU83(d2: Double, d98: Double, d50: Double) -> Double? {
        guard d50 > 0 else { return nil }
        return (d2 - d98) / d50
    }

    /// R50% = V50%Rx / TV
    static func r50(v50: Double, tv: Double) -> Double? {
        guard v50 > 0, tv > 0 else { return nil }
        return v50 / tv
    }

    /// GI(Paddick) = V50%Rx / PIV
    static func gradientIndexPaddick(v50: Double, piv: Double) -> Double? {
        guard v50 > 0, piv > 0 else { return nil }
        return v50 / piv
    }

    /// D2cm を処方線量比 % で表す。
    ///
    /// RTOG 0813 / 0915 の表の見出しは "% of dose prescribed" と "(Gy)" を併記しているが、
    /// 値域（50.0〜94.0）から % が正しい（app/docs/data-sources.md）。
    static func d2cmPercent(d2cmDose: Double, prescriptionDose rx: Double) -> Double? {
        guard d2cmDose >= 0, rx > 0 else { return nil }
        return d2cmDose / rx * 100.0
    }

    /// 入力の物理的な矛盾を検出する。nil の項目は判定対象外。
    static func issues(
        tv: Double?, piv: Double?, tvPIV: Double?, v50: Double?,
        d2: Double?, d98: Double?, d50: Double?
    ) -> [PlanQualityIssue] {
        var found: [PlanQualityIssue] = []

        if let tvPIV, let tv, tvPIV > tv { found.append(.tvPIVExceedsTV) }
        if let tvPIV, let piv, tvPIV > piv { found.append(.tvPIVExceedsPIV) }
        if let v50, let piv, v50 < piv { found.append(.v50LessThanPIV) }
        if let d2, let d98, d98 > d2 { found.append(.d98ExceedsD2) }
        if let d2, let d98, let d50, d50 > d2 || d50 < d98 { found.append(.d50OutOfRange) }

        return found
    }
}
```

- [ ] **Step 4: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（63 件）

- [ ] **Step 5: コミット**

```bash
git add PocketRT/Core/PlanQualityIndices.swift PocketRTTests/PlanQualityIndicesTests.swift
git commit -m "feat: SBRT 品質指標の計算を追加

CI(RTOG/Paddick)、HI(RTOG/ICRU-83)、R50%、GI(Paddick)、D2cm。
必要な入力が揃わない指標は nil を返し 0 として計算しない。
物理的にあり得ない入力の組み合わせも検出する。"
```

---

## Task 7: RTOG 逸脱判定表

**Files:**
- Create: `PocketRT/Core/ConformityCriteria.swift`
- Test: `PocketRTTests/ConformityCriteriaTests.swift`

**Interfaces:**
- Consumes: なし（`PlanQualityIndices` とは独立）
- Produces: `ConformityRow`、`DeviationLevel`、`ConformityLimits`、`ConformityCriteria.table`、`ConformityCriteria.limits(ptvVolume:)`、`ConformityCriteria.judge(value:none:minor:)`

**表の数値は `app/docs/data-sources.md` に転記済みの検証済みのもの。他の値を書かないこと。**

**RTOG 0813 と 0915 の Table 1 は完全に同一であるため、表は 1 つだけ実装する。** 原典 Note 1 が「表にない体積では線形補間が必須」と規定しているため補間する。表の範囲外（PTV < 1.8 cc、> 163.0 cc）は原典に規定がないため外挿せず `nil` を返す。

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/ConformityCriteriaTests.swift` を作成:

```swift
import Testing
@testable import PocketRT

@Suite("ConformityCriteria 判定表")
struct ConformityTableTests {

    @Test("表は 11 行、PTV 体積は昇順")
    func tableShape() {
        #expect(ConformityCriteria.table.count == 11)
        let volumes = ConformityCriteria.table.map(\.ptvVolume)
        #expect(volumes == volumes.sorted())
        #expect(volumes.first == 1.8)
        #expect(volumes.last == 163.0)
    }

    @Test("表の値は原典どおり（PTV 22.0 cc の行）")
    func exactRow22() {
        let l = ConformityCriteria.limits(ptvVolume: 22.0)
        #expect(l != nil)
        #expect(abs(l!.r50None - 4.5) < 0.0001)
        #expect(abs(l!.r50Minor - 5.5) < 0.0001)
        #expect(abs(l!.d2cmNone - 54.0) < 0.0001)
        #expect(abs(l!.d2cmMinor - 63.0) < 0.0001)
    }

    @Test("表の値は原典どおり（PTV 1.8 cc の行 = 下限）")
    func exactRowMin() {
        let l = ConformityCriteria.limits(ptvVolume: 1.8)
        #expect(l != nil)
        #expect(abs(l!.r50None - 5.9) < 0.0001)
        #expect(abs(l!.r50Minor - 7.5) < 0.0001)
        #expect(abs(l!.d2cmNone - 50.0) < 0.0001)
        #expect(abs(l!.d2cmMinor - 57.0) < 0.0001)
    }

    @Test("原典の誤植 >91.0 / >94.0 は < として転記されている")
    func typosCorrected() {
        let l126 = ConformityCriteria.limits(ptvVolume: 126.0)
        let l163 = ConformityCriteria.limits(ptvVolume: 163.0)
        #expect(abs(l126!.d2cmMinor - 91.0) < 0.0001)
        #expect(abs(l163!.d2cmMinor - 94.0) < 0.0001)
        // Minor は None より大きいこと（> と読むと逆転する）
        #expect(l126!.d2cmMinor > l126!.d2cmNone)
        #expect(l163!.d2cmMinor > l163!.d2cmNone)
    }

    @Test("表にない体積は線形補間する（原典 Note 1）— PTV 28.0 cc は 22.0 と 34.0 の中点")
    func linearInterpolation() {
        let l = ConformityCriteria.limits(ptvVolume: 28.0)
        #expect(l != nil)
        // r50None: 4.5 + 0.5*(4.3-4.5) = 4.4
        #expect(abs(l!.r50None - 4.4) < 0.0001)
        // r50Minor: 5.5 + 0.5*(5.3-5.5) = 5.4
        #expect(abs(l!.r50Minor - 5.4) < 0.0001)
        // d2cmNone: 54.0 + 0.5*(58.0-54.0) = 56.0
        #expect(abs(l!.d2cmNone - 56.0) < 0.0001)
        // d2cmMinor: 63.0 + 0.5*(68.0-63.0) = 65.5
        #expect(abs(l!.d2cmMinor - 65.5) < 0.0001)
    }

    @Test("表の範囲外は nil を返す（外挿しない）")
    func outOfRangeReturnsNil() {
        #expect(ConformityCriteria.limits(ptvVolume: 1.0) == nil)
        #expect(ConformityCriteria.limits(ptvVolume: 0) == nil)
        #expect(ConformityCriteria.limits(ptvVolume: 200.0) == nil)
        #expect(ConformityCriteria.limits(ptvVolume: 163.1) == nil)
    }

    @Test("R100% と V20 は体積によらず一定")
    func volumeIndependentLimits() {
        #expect(abs(ConformityCriteria.r100None - 1.2) < 0.0001)
        #expect(abs(ConformityCriteria.r100Minor - 1.5) < 0.0001)
        #expect(abs(ConformityCriteria.v20None - 10.0) < 0.0001)
        #expect(abs(ConformityCriteria.v20Minor - 15.0) < 0.0001)
    }
}

@Suite("ConformityCriteria 逸脱判定")
struct DeviationJudgementTests {

    @Test("none 未満は per protocol")
    func perProtocol() {
        #expect(ConformityCriteria.judge(value: 4.4, none: 4.5, minor: 5.5) == .perProtocol)
    }

    @Test("none 以上 minor 未満は minor deviation")
    func minorDeviation() {
        #expect(ConformityCriteria.judge(value: 5.0, none: 4.5, minor: 5.5) == .minor)
    }

    @Test("minor 以上は major deviation（原典 Note 2）")
    func majorDeviation() {
        #expect(ConformityCriteria.judge(value: 6.0, none: 4.5, minor: 5.5) == .major)
    }

    @Test("境界値は「未満」で判定する（表の表記が < のため）")
    func boundariesAreStrict() {
        // ちょうど none の値は per protocol ではなく minor
        #expect(ConformityCriteria.judge(value: 4.5, none: 4.5, minor: 5.5) == .minor)
        // ちょうど minor の値は minor ではなく major
        #expect(ConformityCriteria.judge(value: 5.5, none: 4.5, minor: 5.5) == .major)
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: コンパイルエラー（`ConformityCriteria` が未定義）

- [ ] **Step 3: 判定表を実装**

`PocketRT/Core/ConformityCriteria.swift` を作成:

```swift
import Foundation

/// 逸脱の段階。原典 Note 2 により「minor を超えるものは major」。
enum DeviationLevel: String, Sendable {
    case perProtocol
    case minor
    case major

    var displayName: String {
        switch self {
        case .perProtocol: String(localized: "Per protocol")
        case .minor:       String(localized: "Minor deviation")
        case .major:       String(localized: "Major deviation")
        }
    }
}

/// 判定表の 1 行
struct ConformityRow: Sendable {
    let ptvVolume: Double
    let r50None: Double
    let r50Minor: Double
    let d2cmNone: Double    // 処方線量比 %
    let d2cmMinor: Double   // 処方線量比 %
}

/// PTV 体積に対する許容値
struct ConformityLimits: Sendable, Equatable {
    let r50None: Double
    let r50Minor: Double
    let d2cmNone: Double
    let d2cmMinor: Double
}

/// RTOG 0813 / 0915 の適合性判定表。
///
/// **両プロトコルの Table 1 は完全に同一**であることを原典 PDF の逐字照合で確認済み
/// （app/docs/data-sources.md）。したがって表は 1 つだけ持つ。
/// 0813 は中心型・5 分割、0915 は末梢型・1〜4 分割で、違いは処方線量と OAR 制約にある。
///
/// 本判定は**公表された表の参照**であり、推奨や指示ではない。
enum ConformityCriteria {

    /// 表の出典表示に使う文字列
    static let sourceLabel = "RTOG 0813 / 0915 Table 1"

    /// 体積に依存しない許容値
    static let r100None = 1.2
    static let r100Minor = 1.5
    static let v20None = 10.0
    static let v20Minor = 15.0

    /// 原典 Table 1 の転記。
    /// 原典の誤植 3 箇所（PTV 3.8 の R100% Minor ".<1.5"、PTV 126.0・163.0 の
    /// D2cm Minor ">91.0" ">94.0"）は補正して転記している（app/docs/data-sources.md）。
    static let table: [ConformityRow] = [
        ConformityRow(ptvVolume:   1.8, r50None: 5.9, r50Minor: 7.5, d2cmNone: 50.0, d2cmMinor: 57.0),
        ConformityRow(ptvVolume:   3.8, r50None: 5.5, r50Minor: 6.5, d2cmNone: 50.0, d2cmMinor: 57.0),
        ConformityRow(ptvVolume:   7.4, r50None: 5.1, r50Minor: 6.0, d2cmNone: 50.0, d2cmMinor: 58.0),
        ConformityRow(ptvVolume:  13.2, r50None: 4.7, r50Minor: 5.8, d2cmNone: 50.0, d2cmMinor: 58.0),
        ConformityRow(ptvVolume:  22.0, r50None: 4.5, r50Minor: 5.5, d2cmNone: 54.0, d2cmMinor: 63.0),
        ConformityRow(ptvVolume:  34.0, r50None: 4.3, r50Minor: 5.3, d2cmNone: 58.0, d2cmMinor: 68.0),
        ConformityRow(ptvVolume:  50.0, r50None: 4.0, r50Minor: 5.0, d2cmNone: 62.0, d2cmMinor: 77.0),
        ConformityRow(ptvVolume:  70.0, r50None: 3.5, r50Minor: 4.8, d2cmNone: 66.0, d2cmMinor: 86.0),
        ConformityRow(ptvVolume:  95.0, r50None: 3.3, r50Minor: 4.4, d2cmNone: 70.0, d2cmMinor: 89.0),
        ConformityRow(ptvVolume: 126.0, r50None: 3.1, r50Minor: 4.0, d2cmNone: 73.0, d2cmMinor: 91.0),
        ConformityRow(ptvVolume: 163.0, r50None: 2.9, r50Minor: 3.7, d2cmNone: 77.0, d2cmMinor: 94.0)
    ]

    /// PTV 体積に対する許容値。
    ///
    /// 原典 Note 1「For values of PTV dimension or volume not specified,
    /// linear interpolation between table entries is required.」に従い線形補間する。
    /// 表の範囲外では原典に規定がないため外挿せず nil を返す。
    static func limits(ptvVolume v: Double) -> ConformityLimits? {
        guard let first = table.first, let last = table.last else { return nil }
        guard v >= first.ptvVolume, v <= last.ptvVolume else { return nil }

        // 完全一致する行があればそのまま返す
        if let exact = table.first(where: { $0.ptvVolume == v }) {
            return ConformityLimits(
                r50None: exact.r50None, r50Minor: exact.r50Minor,
                d2cmNone: exact.d2cmNone, d2cmMinor: exact.d2cmMinor)
        }

        // v を挟む 2 行を探して線形補間
        for i in 0..<(table.count - 1) {
            let lo = table[i]
            let hi = table[i + 1]
            guard v > lo.ptvVolume, v < hi.ptvVolume else { continue }
            let t = (v - lo.ptvVolume) / (hi.ptvVolume - lo.ptvVolume)
            return ConformityLimits(
                r50None:  lo.r50None  + t * (hi.r50None  - lo.r50None),
                r50Minor: lo.r50Minor + t * (hi.r50Minor - lo.r50Minor),
                d2cmNone: lo.d2cmNone + t * (hi.d2cmNone - lo.d2cmNone),
                d2cmMinor: lo.d2cmMinor + t * (hi.d2cmMinor - lo.d2cmMinor))
        }
        return nil
    }

    /// 値を許容値と照合する。表の表記が `<` のため境界値は厳密に判定する。
    static func judge(value: Double, none: Double, minor: Double) -> DeviationLevel {
        if value < none { return .perProtocol }
        if value < minor { return .minor }
        return .major
    }
}
```

- [ ] **Step 4: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（74 件）

- [ ] **Step 5: コミット**

```bash
git add PocketRT/Core/ConformityCriteria.swift PocketRTTests/ConformityCriteriaTests.swift
git commit -m "feat: RTOG 0813/0915 の適合性判定表を追加

両プロトコルの Table 1 は原典 PDF の逐字照合により完全に同一であることを
確認したため、表は1つだけ実装した。原典 Note 1 が線形補間を必須と
規定しているため補間し、表の範囲外は外挿せず nil を返す。
原典の誤植3箇所は補正の根拠を data-sources.md に記録した上で転記した。"
```

---

## Task 8: SBRT 品質指標の画面

**Files:**
- Create: `PocketRT/Features/PlanQuality/PlanQualityViewModel.swift`
- Create: `PocketRT/Features/PlanQuality/PlanQualityView.swift`
- Modify: `PocketRT/PocketRTApp.swift`（5 つ目のタブを追加）

**Interfaces:**
- Consumes: `PlanQualityIndices`（Task 6）、`ConformityCriteria`（Task 7）、`NumberField`、`ResultCard`、`infoToolbarButton()`（Task 2）
- Produces: `PlanQualityView`、`PlanQualityViewModel`、`ProtocolSelection`

**プロトコルは利用者が明示的に選ぶ。分割数からの自動推定はしない。選択と分割数が整合しない場合、および「判定しない」選択時は、指標値のみ表示して判定は出さない。**

- [ ] **Step 1: ViewModel を実装**

`PocketRT/Features/PlanQuality/PlanQualityViewModel.swift` を作成:

```swift
import Foundation

/// 逸脱判定に用いるプロトコル。分割数から自動推定はしない。
enum ProtocolSelection: String, CaseIterable, Identifiable, Sendable {
    case none
    case rtog0915
    case rtog0813

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none:     String(localized: "判定しない")
        case .rtog0915: String(localized: "RTOG 0915（末梢型肺）")
        case .rtog0813: String(localized: "RTOG 0813（中心型肺）")
        }
    }

    /// プロトコルが想定する分割数
    var expectedFractions: ClosedRange<Int>? {
        switch self {
        case .none:     nil
        case .rtog0915: 1...4
        case .rtog0813: 5...5
        }
    }
}

@Observable
final class PlanQualityViewModel {

    // 入力（文字列で保持し、Double? に変換する）
    var tvText = ""            // PTV 体積 (cc)
    var rxText = ""            // 処方線量 (Gy)
    var pivText = ""           // 処方等線量体積 (cc)
    var tvPIVText = ""         // PTV 内で処方線量以上の体積 (cc)
    var v50Text = ""           // 50% 等線量体積 (cc)
    var dmaxText = ""          // 最大線量 (Gy)
    var d2Text = ""            // D2% (Gy)
    var d98Text = ""           // D98% (Gy)
    var d50Text = ""           // D50% (Gy)
    var d2cmText = ""          // PTV から 2cm 外側の最大線量 (Gy)
    var fractionsText = ""     // 分割数
    var selectedProtocol: ProtocolSelection = .none

    // 正の値のみ受け付ける。0・負値・非数値は nil
    private func positive(_ s: String) -> Double? {
        guard let v = Double(s), v > 0 else { return nil }
        return v
    }

    var tv: Double? { positive(tvText) }
    var rx: Double? { positive(rxText) }
    var piv: Double? { positive(pivText) }
    var tvPIV: Double? { positive(tvPIVText) }
    var v50: Double? { positive(v50Text) }
    var dmax: Double? { positive(dmaxText) }
    var d2: Double? { positive(d2Text) }
    var d98: Double? { positive(d98Text) }
    var d50: Double? { positive(d50Text) }
    var d2cmDose: Double? { positive(d2cmText) }
    var fractions: Int? {
        guard let n = Int(fractionsText), n > 0 else { return nil }
        return n
    }

    func error(for text: String, value: Double?) -> String? {
        guard !text.isEmpty else { return nil }
        return value == nil ? String(localized: "正の数値を入力") : nil
    }

    // 矛盾検出
    var issues: [PlanQualityIssue] {
        PlanQualityIndices.issues(
            tv: tv, piv: piv, tvPIV: tvPIV, v50: v50, d2: d2, d98: d98, d50: d50)
    }

    // 指標。入力が揃わないものは nil
    var ciRTOG: Double? {
        guard let piv, let tv else { return nil }
        return PlanQualityIndices.conformityIndexRTOG(piv: piv, tv: tv)
    }
    var ciPaddick: Double? {
        guard let tvPIV, let tv, let piv else { return nil }
        return PlanQualityIndices.conformityIndexPaddick(tvPIV: tvPIV, tv: tv, piv: piv)
    }
    var hiRTOG: Double? {
        guard let dmax, let rx else { return nil }
        return PlanQualityIndices.homogeneityIndexRTOG(maxDose: dmax, prescriptionDose: rx)
    }
    var hiICRU83: Double? {
        guard let d2, let d98, let d50 else { return nil }
        return PlanQualityIndices.homogeneityIndexICRU83(d2: d2, d98: d98, d50: d50)
    }
    var r50Value: Double? {
        guard let v50, let tv else { return nil }
        return PlanQualityIndices.r50(v50: v50, tv: tv)
    }
    var giPaddick: Double? {
        guard let v50, let piv else { return nil }
        return PlanQualityIndices.gradientIndexPaddick(v50: v50, piv: piv)
    }
    var d2cmValue: Double? {
        guard let d2cmDose, let rx else { return nil }
        return PlanQualityIndices.d2cmPercent(d2cmDose: d2cmDose, prescriptionDose: rx)
    }

    // MARK: - 逸脱判定

    /// 判定が適用できない理由。nil なら適用できる。
    var judgementBlockedReason: String? {
        if selectedProtocol == .none {
            return String(localized: "プロトコルが選択されていません")
        }
        guard let tv else {
            return String(localized: "PTV 体積が未入力です")
        }
        guard ConformityCriteria.limits(ptvVolume: tv) != nil else {
            return String(localized: "PTV 体積が表の範囲（1.8〜163.0 cc）外のため判定できません")
        }
        if let expected = selectedProtocol.expectedFractions, let n = fractions, !expected.contains(n) {
            return String(localized: "選択したプロトコルの分割数と一致しません")
        }
        if fractions == nil {
            return String(localized: "分割数が未入力です")
        }
        if !issues.isEmpty {
            return String(localized: "入力に矛盾があるため判定できません")
        }
        return nil
    }

    var limits: ConformityLimits? {
        guard judgementBlockedReason == nil, let tv else { return nil }
        return ConformityCriteria.limits(ptvVolume: tv)
    }

    var r50Deviation: DeviationLevel? {
        guard let limits, let v = r50Value else { return nil }
        return ConformityCriteria.judge(value: v, none: limits.r50None, minor: limits.r50Minor)
    }

    var d2cmDeviation: DeviationLevel? {
        guard let limits, let v = d2cmValue else { return nil }
        return ConformityCriteria.judge(value: v, none: limits.d2cmNone, minor: limits.d2cmMinor)
    }

    var r100Deviation: DeviationLevel? {
        guard judgementBlockedReason == nil, let v = ciRTOG else { return nil }
        return ConformityCriteria.judge(
            value: v, none: ConformityCriteria.r100None, minor: ConformityCriteria.r100Minor)
    }
}
```

- [ ] **Step 2: 画面を実装**

`PocketRT/Features/PlanQuality/PlanQualityView.swift` を作成:

```swift
import SwiftUI

struct PlanQualityView: View {
    @State private var vm = PlanQualityViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Group {
                        Text("標的と処方").font(.headline)
                        NumberField(label: "PTV 体積", unit: "cc", value: $vm.tvText,
                                    error: vm.error(for: vm.tvText, value: vm.tv))
                        NumberField(label: "処方線量", unit: "Gy", value: $vm.rxText,
                                    error: vm.error(for: vm.rxText, value: vm.rx))
                        NumberField(label: "分割数", unit: "Fr", value: $vm.fractionsText,
                                    error: vm.fractionsText.isEmpty || vm.fractions != nil ? nil : "正の整数を入力")
                    }

                    Divider()

                    Group {
                        Text("等線量体積").font(.headline)
                        NumberField(label: "PIV", unit: "cc", value: $vm.pivText,
                                    error: vm.error(for: vm.pivText, value: vm.piv))
                        NumberField(label: "PTV∩PIV", unit: "cc", value: $vm.tvPIVText,
                                    error: vm.error(for: vm.tvPIVText, value: vm.tvPIV))
                        NumberField(label: "V50%", unit: "cc", value: $vm.v50Text,
                                    error: vm.error(for: vm.v50Text, value: vm.v50))
                        Text("PIV は処方線量以上を受ける全体積、PTV∩PIV は PTV のうち処方線量以上を受ける体積、V50% は処方線量の 50% 以上を受ける体積。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    Group {
                        Text("線量統計").font(.headline)
                        NumberField(label: "Dmax", unit: "Gy", value: $vm.dmaxText,
                                    error: vm.error(for: vm.dmaxText, value: vm.dmax))
                        NumberField(label: "D2%", unit: "Gy", value: $vm.d2Text,
                                    error: vm.error(for: vm.d2Text, value: vm.d2))
                        NumberField(label: "D50%", unit: "Gy", value: $vm.d50Text,
                                    error: vm.error(for: vm.d50Text, value: vm.d50))
                        NumberField(label: "D98%", unit: "Gy", value: $vm.d98Text,
                                    error: vm.error(for: vm.d98Text, value: vm.d98))
                        NumberField(label: "D2cm", unit: "Gy", value: $vm.d2cmText,
                                    error: vm.error(for: vm.d2cmText, value: vm.d2cmDose))
                    }

                    if !vm.issues.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(vm.issues, id: \.rawValue) { issue in
                                Label(issue.message, systemImage: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.1)))
                    }

                    ResultCard(title: "指標") {
                        VStack(alignment: .leading, spacing: 6) {
                            indexRow("CI (RTOG)", vm.ciRTOG, format: "%.3f")
                            indexRow("CI (Paddick)", vm.ciPaddick, format: "%.3f")
                            indexRow("HI (RTOG)", vm.hiRTOG, format: "%.3f")
                            indexRow("HI (ICRU-83)", vm.hiICRU83, format: "%.3f")
                            indexRow("R50%", vm.r50Value, format: "%.2f")
                            indexRow("GI (Paddick)", vm.giPaddick, format: "%.2f")
                            indexRow("D2cm", vm.d2cmValue, format: "%.1f", suffix: " %Rx")
                        }
                    }

                    Divider()

                    Group {
                        Text("プロトコル逸脱判定").font(.headline)
                        Picker("プロトコル", selection: $vm.selectedProtocol) {
                            ForEach(ProtocolSelection.allCases) { p in
                                Text(p.displayName).tag(p)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    ResultCard(title: "判定", isDisabled: vm.judgementBlockedReason != nil) {
                        if let reason = vm.judgementBlockedReason {
                            Text(reason)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                deviationRow("R100% (= CI RTOG)", vm.r100Deviation)
                                deviationRow("R50%", vm.r50Deviation)
                                deviationRow("D2cm", vm.d2cmDeviation)
                                if let l = vm.limits {
                                    Text(String(format: "許容値: R50%% < %.2f (none) / < %.2f (minor)、D2cm < %.1f%% / < %.1f%%",
                                                l.r50None, l.r50Minor, l.d2cmNone, l.d2cmMinor))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Text("出典: \(ConformityCriteria.sourceLabel)。表にない PTV 体積は原典 Note 1 に従い線形補間しています。本判定は公表された表の参照であり、推奨や指示ではありません。")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("品質指標")
            .navigationBarTitleDisplayMode(.inline)
            .infoToolbarButton()
        }
    }

    @ViewBuilder
    private func indexRow(_ label: String, _ value: Double?, format: String, suffix: String = "") -> some View {
        HStack {
            Text(label).font(.callout)
            Spacer()
            if let value {
                Text(String(format: format, value) + suffix)
                    .font(.body.monospacedDigit())
                    .bold()
            } else {
                Text("入力待ち")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    @ViewBuilder
    private func deviationRow(_ label: String, _ level: DeviationLevel?) -> some View {
        HStack {
            Text(label).font(.callout)
            Spacer()
            if let level {
                Text(level.displayName)
                    .font(.callout.bold())
                    .foregroundStyle(color(for: level))
            } else {
                Text("入力待ち")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func color(for level: DeviationLevel) -> Color {
        switch level {
        case .perProtocol: .green
        case .minor:       .orange
        case .major:       .red
        }
    }
}
```

- [ ] **Step 3: タブを追加**

`PocketRT/PocketRTApp.swift` の `TabView` に 5 つ目のタブを追加する（`ScheduleView()` の直後）:

```swift
                PlanQualityView()
                    .tabItem { Label("品質", systemImage: "checkmark.seal") }
```

- [ ] **Step 4: ビルドとテストの確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（74 件）

- [ ] **Step 5: シミュレータで動作確認**

シミュレータで「品質」タブを開き、次を入力して結果を確認する。

PTV 体積 22.0 / 処方線量 48.0 / 分割数 4 / PIV 24.0 / PTV∩PIV 18.0 / V50% 90.0 / Dmax 60.0 / D2% 52.0 / D50% 48.0 / D98% 45.0 / D2cm 24.0、プロトコル「RTOG 0915（末梢型肺）」

期待される指標（すべて手計算で検算済み）:

| 指標 | 計算 | 表示 |
|---|---|---|
| CI (RTOG) | 24.0 / 22.0 | 1.091 |
| CI (Paddick) | 18.0² / (22.0 × 24.0) = 324 / 528 | 0.614 |
| HI (RTOG) | 60.0 / 48.0 | 1.250 |
| HI (ICRU-83) | (52.0 − 45.0) / 48.0 | 0.146 |
| R50% | 90.0 / 22.0 | 4.09 |
| GI (Paddick) | 90.0 / 24.0 | 3.75 |
| D2cm | 24.0 / 48.0 × 100 | 50.0 %Rx |

期待される判定（PTV 22.0 cc は表の行と完全一致するため補間なし。許容値は R50% none 4.5 / minor 5.5、D2cm none 54.0 / minor 63.0）:

| 項目 | 値 | 判定 | 理由 |
|---|---|---|---|
| R100% | 1.091 | Per protocol | 1.091 < 1.2 |
| R50% | 4.09 | Per protocol | 4.09 < 4.5 |
| D2cm | 50.0 | Per protocol | 50.0 < 54.0 |

続けて次も確認する。

- **分割数を 5 に変える** → 判定が「選択したプロトコルの分割数と一致しません」に変わる（RTOG 0915 は 1〜4 分割）
- **PTV 体積を 200 に変える** → 「PTV 体積が表の範囲（1.8〜163.0 cc）外のため判定できません」
- **PTV∩PIV を 30.0 に変える**（PTV 22.0 を超える）→ 矛盾の警告が出て判定が止まる
- **V50% を空にする** → R50% と GI が「入力待ち」になり、他の指標は表示され続ける

- [ ] **Step 6: コミット**

```bash
git add PocketRT/Features/PlanQuality PocketRT/PocketRTApp.swift
git commit -m "feat: SBRT 品質指標タブを追加

入力は全定義の和集合とし、必要な入力が揃った指標から定義名を明記して
一覧表示する。モード切替は設けない。プロトコルは利用者が明示的に選び、
分割数からの自動推定はしない。判定できない場合は理由を表示する。"
```

---

## Task 9: 月グリッドの生成

**Files:**
- Modify: `PocketRT/Core/Models.swift`（`MonthGrid` を追加）
- Modify: `PocketRT/Core/ScheduleCalculator.swift`（`monthGrids` を追加）
- Test: `PocketRTTests/MonthGridTests.swift`

**Interfaces:**
- Produces: `MonthGrid`（`firstDay`/`leadingBlanks`/`dayCount`）、`ScheduleCalculator.monthGrids(from:monthCount:calendar:)`

**`leadingBlanks` は日曜始まりのカレンダーで月初の前に置く空セル数。日曜=0、月曜=1、…、土曜=6。**

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/MonthGridTests.swift` を作成。2026 年 8 月 1 日は土曜、9 月 1 日は火曜、10 月 1 日は木曜:

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("ScheduleCalculator.monthGrids")
struct MonthGridTests {

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var c = DateComponents()
        c.year = y; c.month = m; c.day = d
        return Calendar.jstGregorian.date(from: c)!
    }

    @Test("開始日の月から指定した月数ぶん返す")
    func returnsRequestedMonthCount() {
        let grids = ScheduleCalculator.monthGrids(from: date(2026, 8, 3), monthCount: 3)
        #expect(grids.count == 3)
        let cal = Calendar.jstGregorian
        #expect(cal.component(.month, from: grids[0].firstDay) == 8)
        #expect(cal.component(.month, from: grids[1].firstDay) == 9)
        #expect(cal.component(.month, from: grids[2].firstDay) == 10)
    }

    @Test("開始日が月の途中でも月初から始まる")
    func startsAtFirstOfMonth() {
        let grids = ScheduleCalculator.monthGrids(from: date(2026, 8, 27), monthCount: 1)
        let cal = Calendar.jstGregorian
        #expect(cal.component(.day, from: grids[0].firstDay) == 1)
        #expect(cal.component(.month, from: grids[0].firstDay) == 8)
    }

    @Test("2026年8月は土曜始まり → leadingBlanks = 6、31日")
    func august2026() {
        let g = ScheduleCalculator.monthGrids(from: date(2026, 8, 1), monthCount: 1)[0]
        #expect(g.leadingBlanks == 6)
        #expect(g.dayCount == 31)
    }

    @Test("2026年9月は火曜始まり → leadingBlanks = 2、30日")
    func september2026() {
        let g = ScheduleCalculator.monthGrids(from: date(2026, 9, 1), monthCount: 1)[0]
        #expect(g.leadingBlanks == 2)
        #expect(g.dayCount == 30)
    }

    @Test("2026年10月は木曜始まり → leadingBlanks = 4、31日")
    func october2026() {
        let g = ScheduleCalculator.monthGrids(from: date(2026, 10, 1), monthCount: 1)[0]
        #expect(g.leadingBlanks == 4)
        #expect(g.dayCount == 31)
    }

    @Test("うるう年の2月は29日、平年は28日")
    func february() {
        let leap = ScheduleCalculator.monthGrids(from: date(2028, 2, 1), monthCount: 1)[0]
        #expect(leap.dayCount == 29)
        let common = ScheduleCalculator.monthGrids(from: date(2026, 2, 1), monthCount: 1)[0]
        #expect(common.dayCount == 28)
    }

    @Test("年をまたいでも連続する")
    func crossesYearBoundary() {
        let grids = ScheduleCalculator.monthGrids(from: date(2026, 12, 15), monthCount: 3)
        let cal = Calendar.jstGregorian
        #expect(grids.count == 3)
        #expect(cal.component(.year, from: grids[0].firstDay) == 2026)
        #expect(cal.component(.month, from: grids[0].firstDay) == 12)
        #expect(cal.component(.year, from: grids[2].firstDay) == 2027)
        #expect(cal.component(.month, from: grids[2].firstDay) == 2)
    }

    @Test("monthCount が 0 以下なら空を返す")
    func nonPositiveMonthCount() {
        #expect(ScheduleCalculator.monthGrids(from: date(2026, 8, 1), monthCount: 0).isEmpty)
        #expect(ScheduleCalculator.monthGrids(from: date(2026, 8, 1), monthCount: -1).isEmpty)
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: コンパイルエラー（`monthGrids` が未定義）

- [ ] **Step 3: `MonthGrid` を追加**

`PocketRT/Core/Models.swift` の末尾に追加:

```swift
/// カレンダー表示用の 1 ヶ月ぶんのグリッド情報
struct MonthGrid: Identifiable, Hashable {
    /// 月初（その月の 1 日 0:00）
    let firstDay: Date
    /// 日曜始まりのグリッドで月初の前に置く空セル数（日曜=0 … 土曜=6）
    let leadingBlanks: Int
    /// その月の日数
    let dayCount: Int

    var id: Date { firstDay }
}
```

- [ ] **Step 4: `monthGrids` を実装**

`PocketRT/Core/ScheduleCalculator.swift` の `ScheduleCalculator` 内に追加:

```swift
    /// 開始日の属する月から `monthCount` ヶ月ぶんのグリッド情報を返す。
    static func monthGrids(
        from startDate: Date,
        monthCount: Int,
        calendar: Calendar = .jstGregorian
    ) -> [MonthGrid] {
        guard monthCount > 0 else { return [] }

        let comps = calendar.dateComponents([.year, .month], from: startDate)
        guard let firstMonth = calendar.date(from: comps) else { return [] }

        var grids: [MonthGrid] = []
        for offset in 0..<monthCount {
            guard let first = calendar.date(byAdding: .month, value: offset, to: firstMonth),
                  let range = calendar.range(of: .day, in: .month, for: first) else { continue }
            // weekday は日曜=1 … 土曜=7。空セル数は 0 起点にする
            let weekday = calendar.component(.weekday, from: first)
            grids.append(MonthGrid(
                firstDay: first,
                leadingBlanks: weekday - 1,
                dayCount: range.count))
        }
        return grids
    }
```

- [ ] **Step 5: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（82 件）

- [ ] **Step 6: コミット**

```bash
git add PocketRT/Core/Models.swift PocketRT/Core/ScheduleCalculator.swift PocketRTTests/MonthGridTests.swift
git commit -m "feat: カレンダー表示用の月グリッド生成を追加"
```

---

## Task 10: 3 ヶ月カレンダーの表示

**Files:**
- Create: `PocketRT/Features/Schedule/TreatmentCalendarView.swift`
- Modify: `PocketRT/Features/Schedule/ScheduleView.swift`（カレンダーを組み込む）

**Interfaces:**
- Consumes: `ScheduleCalculator.monthGrids`（Task 9）、`ScheduleResult`、`ScheduleViewModel`
- Produces: `TreatmentCalendarView(schedule:holidays:includeHolidays:overrideOff:today:)`

> **記述の訂正（2026-08-03）**: 初版は引数に `includeWeekends:` を含めていたが、本タスクの Step 1 のコードにも Step 2 の呼び出し側にも存在せず、**そもそも不要**である。`backgroundColor` は `isTreatment` を最初に評価するため、`includeWeekends` が true なら土日は照射日として緑になり、false なら非照射日として灰色になる。灰色の分岐は「照射日でない土日」にしか到達しない。土日のルールは既に `ScheduleResult.treatmentDays` に織り込まれているため、View が改めて知る必要がない。

**表示専用。タップによる休止日の登録・編集は行わない**（spec §7.1）。既存の 14 日リストは残す。

- [ ] **Step 1: カレンダーを実装**

`PocketRT/Features/Schedule/TreatmentCalendarView.swift` を作成:

```swift
import SwiftUI

struct TreatmentCalendarView: View {
    let schedule: ScheduleResult
    let holidays: HolidayProvider
    let includeHolidays: Bool
    let overrideOff: Set<DateKey>
    let today: Date
    var monthCount: Int = 3

    private let calendar = Calendar.jstGregorian
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    private var treatmentKeys: [DateKey: Int] {
        var map: [DateKey: Int] = [:]
        for (i, d) in schedule.treatmentDays.enumerated() {
            map[DateKey(from: d, calendar: calendar)] = i + 1
        }
        return map
    }

    private var grids: [MonthGrid] {
        ScheduleCalculator.monthGrids(
            from: schedule.startDate, monthCount: monthCount, calendar: calendar)
    }

    private var monthFormatter: DateFormatter {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("yMMMM")
        return f
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            weekdayHeader

            ForEach(grids) { grid in
                VStack(alignment: .leading, spacing: 4) {
                    Text(monthFormatter.string(from: grid.firstDay))
                        .font(.subheadline.bold())
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(0..<grid.leadingBlanks, id: \.self) { _ in
                            Color.clear.frame(height: 34)
                        }
                        ForEach(1...grid.dayCount, id: \.self) { day in
                            if let date = calendar.date(byAdding: .day, value: day - 1, to: grid.firstDay) {
                                dayCell(date)
                            }
                        }
                    }
                }
            }

            legend

            if schedule.endDate > lastDisplayedDay {
                Text("治療期間は表示範囲（\(monthCount) ヶ月）を超えています。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var lastDisplayedDay: Date {
        guard let last = grids.last,
              let end = calendar.date(byAdding: .day, value: last.dayCount - 1, to: last.firstDay)
        else { return schedule.startDate }
        return end
    }

    private var weekdayHeader: some View {
        HStack(spacing: 2) {
            ForEach(Array(calendar.shortWeekdaySymbols.enumerated()), id: \.offset) { i, symbol in
                Text(symbol)
                    .font(.caption2)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(i == 0 ? .red : (i == 6 ? .blue : .secondary))
            }
        }
    }

    @ViewBuilder
    private func dayCell(_ date: Date) -> some View {
        let key = DateKey(from: date, calendar: calendar)
        let frNumber = treatmentKeys[key]
        let isToday = calendar.isDate(date, inSameDayAs: today)
        let inPeriod = date >= calendar.startOfDay(for: schedule.startDate)
            && date <= calendar.startOfDay(for: schedule.endDate)

        VStack(spacing: 1) {
            Text("\(calendar.component(.day, from: date))")
                .font(.caption2)
            if let frNumber {
                Text("\(frNumber)")
                    .font(.caption2.bold())
            } else {
                Text(" ").font(.caption2)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(backgroundColor(date: date, key: key, isTreatment: frNumber != nil, inPeriod: inPeriod))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(isToday ? Color.accentColor : .clear, lineWidth: 2)
        )
        .foregroundStyle(inPeriod ? .primary : .tertiary)
    }

    private func backgroundColor(date: Date, key: DateKey, isTreatment: Bool, inPeriod: Bool) -> Color {
        if isTreatment { return .green.opacity(0.25) }
        guard inPeriod else { return .clear }
        if overrideOff.contains(key) { return .red.opacity(0.15) }
        if holidays.holidayName(date) != nil && !includeHolidays { return .orange.opacity(0.15) }
        let wd = calendar.component(.weekday, from: date)
        if wd == 1 || wd == 7 { return Color(.systemGray5) }
        return .clear
    }

    private var legend: some View {
        HStack(spacing: 12) {
            legendItem(.green.opacity(0.25), "照射日")
            legendItem(Color(.systemGray5), "土日")
            legendItem(.orange.opacity(0.15), "祝日")
            legendItem(.red.opacity(0.15), "個別休止")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private func legendItem(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 3) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(label)
        }
    }
}
```

- [ ] **Step 2: `ScheduleView` に組み込む**

`PocketRT/Features/Schedule/ScheduleView.swift` の「予測」`ResultCard` の直後（既存の 14 日リストの前）に追加する:

```swift
                    if let s = vm.schedule {
                        ResultCard(title: "カレンダー") {
                            TreatmentCalendarView(
                                schedule: s,
                                holidays: vm.holidays,
                                includeHolidays: vm.includeHolidays,
                                overrideOff: vm.overrideOff,
                                today: Date())
                        }
                    }
```

- [ ] **Step 3: ビルドとテストの確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（82 件）

- [ ] **Step 4: シミュレータで動作確認**

「予定」タブで 60 Gy / 30 Fr、開始日 2026-08-03 を入力し、次を確認する。

- 8 月のグリッドが土曜始まり（1 日が最右列）
- 8/3 が Fr1、8/10 が Fr6、8/12 が Fr7（8/11 の山の日を挟む）
- 土日がグレー、8/11 がオレンジ
- 3 ヶ月ぶん（8・9・10 月）が表示される

- [ ] **Step 5: コミット**

```bash
git add PocketRT/Features/Schedule/TreatmentCalendarView.swift PocketRT/Features/Schedule/ScheduleView.swift
git commit -m "feat: 予定タブに3ヶ月カレンダーを追加

治療期間全体を俯瞰するための表示専用カレンダー。照射日には Fr 番号を、
休止日は理由（土日/祝日/個別休止）で色分けする。登録・編集は
現行の DatePicker 方式のまま変更していない。"
```

---

## Task 11: 計算結果への出典併記

**Files:**
- Modify: `PocketRT/Features/SimpleCalc/SimpleCalcViewModel.swift`、`SimpleCalcView.swift`
- Modify: `PocketRT/Features/Schedule/ScheduleViewModel.swift`、`ScheduleView.swift`
- Test: `PocketRTTests/CitationTests.swift`（追記）

**Interfaces:**
- Consumes: `Citation`、`FractionationPreset`（Task 1）
- Produces: `SimpleCalcViewModel.activeCitations: [Citation]`、`ScheduleViewModel.activeCitations: [Citation]`（プリセットが複数の試験に依拠しうるため配列。空配列＝出典を出さない）

**プリセットから入力した場合にのみ、計算結果カードに出典を併記する（spec §4.4.1）。**

**重要な設計上の注意**: プリセット適用後にユーザーが数値を編集すると、出典の帰属が誤りになる。「出典: JCOG0403」と表示されている隣に、ユーザーが手入力した別の線量の結果が出ている状態は、**出典表示がない場合より有害**である。したがって**現在の入力値がプリセットと一致する場合にのみ出典を返す**。

**MultiCourse は対象外とする。** コースごとに別のプリセットを適用でき、合算 BED は複数の出典にまたがるため、「この結果の出典」を単一に定められない。誤った帰属を出すより出さない方がよい。

- [ ] **Step 1: 失敗するテストを書く**

`PocketRTTests/CitationTests.swift` の末尾に追記:

```swift
@Suite("計算結果への出典併記")
struct ActiveCitationTests {

    private var jcog0403Preset: FractionationPreset {
        FractionationPresets.all.first { $0.citations.contains { $0.id == "jcog0403" } }!
    }

    @Test("プリセット適用直後は出典を返す")
    func citationAfterApply() {
        let vm = SimpleCalcViewModel()
        vm.apply(preset: jcog0403Preset)
        #expect(vm.activeCitations.map(\.id) == ["jcog0403"])
    }

    @Test("何も適用していなければ nil")
    func noCitationInitially() {
        let vm = SimpleCalcViewModel()
        #expect(vm.activeCitations.isEmpty)
    }

    @Test("総線量を編集すると出典が外れる（誤帰属を防ぐ）")
    func citationClearedOnDoseEdit() {
        let vm = SimpleCalcViewModel()
        vm.apply(preset: jcog0403Preset)
        vm.totalDoseText = "50"
        #expect(vm.activeCitations.isEmpty)
    }

    @Test("分割数を編集すると出典が外れる")
    func citationClearedOnFractionsEdit() {
        let vm = SimpleCalcViewModel()
        vm.apply(preset: jcog0403Preset)
        vm.fractionsText = "5"
        #expect(vm.activeCitations.isEmpty)
    }

    @Test("編集して元の値に戻せば出典が復活する")
    func citationRestoredWhenValuesMatchAgain() {
        let vm = SimpleCalcViewModel()
        let p = jcog0403Preset
        vm.apply(preset: p)
        vm.totalDoseText = "50"
        #expect(vm.activeCitations.isEmpty)
        vm.totalDoseText = "48"
        #expect(vm.activeCitations.map(\.id) == ["jcog0403"])
    }

    @Test("ScheduleViewModel も同じ挙動")
    func scheduleViewModelBehavesSame() {
        let vm = ScheduleViewModel()
        vm.apply(preset: jcog0403Preset)
        #expect(vm.activeCitations.map(\.id) == ["jcog0403"])
        vm.fractionsText = "30"
        #expect(vm.activeCitations.isEmpty)
    }
}
```

- [ ] **Step 2: テストが失敗することを確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: コンパイルエラー（`activeCitations` が未定義）

- [ ] **Step 3: `SimpleCalcViewModel` に実装**

`PocketRT/Features/SimpleCalc/SimpleCalcViewModel.swift` の `apply(preset:)`（44 行目付近）を差し替え、プロパティを追加する:

```swift
    /// 直近に適用したプリセット。入力が編集されても保持し、
    /// 出典を出すかどうかは `activeCitations` が値の一致で判定する。
    @ObservationIgnored private var appliedPreset: FractionationPreset?

    /// 現在の入力がプリセットと一致する場合のみ出典を返す。
    ///
    /// プリセット適用後にユーザーが数値を編集した場合、その結果はもはや
    /// プリセットの出典に帰属しない。誤った帰属を表示しないための判定。
    var activeCitations: [Citation] {
        guard let p = appliedPreset,
              let d = totalDose, let n = fractions,
              abs(d - p.totalDose) < 0.001, n == p.fractions
        else { return [] }
        return p.citations
    }

    func apply(preset: FractionationPreset) {
        totalDoseText = preset.totalDose == preset.totalDose.rounded()
            ? "\(Int(preset.totalDose))"
            : String(format: "%.2f", preset.totalDose)
        fractionsText = "\(preset.fractions)"
        alphaBetaText = String(format: "%.1f", preset.recommendedAlphaBeta)
        appliedPreset = preset
    }
```

既存の `apply(preset:)` に `alphaBetaText` の代入がない場合はその行を削除し、元の実装の代入内容を保ったまま `appliedPreset = preset` の 1 行だけを追加すること。

- [ ] **Step 4: `ScheduleViewModel` に実装**

`PocketRT/Features/Schedule/ScheduleViewModel.swift` の `apply(preset:)`（117 行目付近）に同じ仕組みを追加する:

```swift
    @ObservationIgnored private var appliedPreset: FractionationPreset?

    var activeCitations: [Citation] {
        guard let p = appliedPreset,
              let d = totalDose, let n = fractions,
              abs(d - p.totalDose) < 0.001, n == p.fractions
        else { return [] }
        return p.citations
    }
```

`apply(preset:)` の末尾に `appliedPreset = preset` を追加する。

- [ ] **Step 5: 結果カードに表示する**

`SimpleCalcView.swift` の結果 `ResultCard` の内容の末尾、および `ScheduleView.swift` の「予測」`ResultCard` の内容の末尾に追加する:

```swift
                            if !vm.activeCitations.isEmpty {
                                Divider()
                                HStack(spacing: 4) {
                                    Image(systemName: "text.book.closed")
                                        .font(.caption2)
                                    Text("出典: " + vm.activeCitations.map(\.shortLabel).joined(separator: " / "))
                                        .font(.caption2)
                                }
                                .foregroundStyle(.secondary)
                            }
```

- [ ] **Step 6: テストが通ることを確認**

Run: `xcodegen generate && xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（88 件）

- [ ] **Step 7: シミュレータで動作確認**

「計算」タブでプリセット「早期肺癌 末梢」を選ぶと結果カードに「出典: JCOG0403」が出ること、総線量を 48 → 50 に変えると出典表示が消えること、48 に戻すと再び出ることを確認する。

- [ ] **Step 8: コミット**

```bash
git add PocketRT/Features/SimpleCalc PocketRT/Features/Schedule PocketRTTests/CitationTests.swift
git commit -m "feat: プリセット由来の計算結果に出典を併記

入力がプリセットと一致する場合のみ出典を出す。適用後に数値を編集した
結果に出典が残ると誤った帰属になるため、値の一致で判定する。
MultiCourse は合算が複数の出典にまたがるため対象外とした。"
```

---

## Task 12: 英語翻訳の投入

**Files:**
- Modify: `PocketRT/Localizable.xcstrings`（en 列を埋める）

**Interfaces:**
- Consumes: Task 5 で導入した String Catalog、Task 1〜11 で追加された全 UI 文字列

**この工程が落ちても、アプリは日本語のみで完全に動作する。**

- [ ] **Step 1: 文字列を抽出する**

ビルドすると Xcode が String Catalog に文字列を追記する。

```bash
xcodegen generate
xcodebuild build -project PocketRT.xcodeproj -scheme PocketRT \
  -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -5
```

抽出された件数を確認する:

```bash
python3 -c "
import json
d = json.load(open('PocketRT/Localizable.xcstrings'))
print('抽出された文字列:', len(d['strings']))
"
```

- [ ] **Step 2: 医学用語の訳語表に従って en を埋める**

`PocketRT/Localizable.xcstrings` の各エントリに `en` の `localizations` を追加する。**訳語は既存の英文ガイドライン・論文の用語に合わせる。**主要な用語:

| 日本語 | English |
|---|---|
| 計算 | Calculate |
| 合算 | Cumulative |
| 換算 | Convert |
| 予定 | Schedule |
| 品質 | Plan QA |
| 総線量 | Total dose |
| 分割数 | Fractions |
| 1回線量 | Dose per fraction |
| 通常分割 | Conventional fractionation |
| 中等度寡分割 | Moderate hypofractionation |
| SRT（頭蓋内） | SRT (intracranial) |
| SBRT（体幹部） | SBRT (extracranial) |
| 緩和 | Palliative |
| 開始日 | Start date |
| 終了予定日 | Scheduled end date |
| 治療期間 | Treatment duration |
| 照射日 | Treatment day |
| 土日 | Weekend |
| 祝日 | Public holiday |
| 個別休止 | Manual break |
| 強制照射日 | Forced treatment day |
| 強制休止日 | Forced rest day |
| 土日も照射 | Treat on weekends |
| 祝日も照射 | Treat on public holidays |
| プリセットから選ぶ | Choose from presets |
| 出典 | Source |
| 情報 | Info |
| 免責事項 | Disclaimer |
| プライバシーポリシー | Privacy policy |
| バージョン | Version |
| 計算式と α/β | Formulas and α/β |
| プリセットの出典 | Preset sources |
| 判定しない | No evaluation |
| 入力待ち | Awaiting input |
| 正の数値を入力 | Enter a positive number |
| 正の整数を入力 | Enter a positive integer |
| 数値を入力 | Enter a number |
| 整数を入力 | Enter an integer |
| 標的と処方 | Target and prescription |
| 等線量体積 | Isodose volumes |
| 線量統計 | Dose statistics |
| 指標 | Indices |
| 判定 | Evaluation |
| プロトコル逸脱判定 | Protocol deviation check |
| 広く用いられる慣用レジメン。特定の一次文献に基づかない | Widely used conventional regimen; not based on a specific primary source |

上表にない文字列（解説文など長文を含む）も同じ方針で訳す。**訳が定まらないものは日本語のままにせず、`app/docs/data-sources.md` に相当する記録を残して次回に送る。**

- [ ] **Step 3: 未訳の残りを確認する**

```bash
python3 -c "
import json
d = json.load(open('PocketRT/Localizable.xcstrings'))
missing = [k for k, v in d['strings'].items()
           if 'en' not in v.get('localizations', {})]
print('未訳:', len(missing))
for m in missing[:20]: print(' -', m)
"
```

- [ ] **Step 4: 英語環境で動作確認**

シミュレータの言語設定を English に変更してアプリを起動し、全 5 タブと情報画面を開いて日本語が残っていないことを確認する。日付表示が英語圏の書式（`Aug 3, 2026` 等）になることも確認する。

- [ ] **Step 5: テストの確認**

Run: `xcodebuild test -project PocketRT.xcodeproj -scheme PocketRT -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -20`
Expected: 全テスト通過（88 件）

- [ ] **Step 6: コミット**

```bash
git add PocketRT/Localizable.xcstrings
git commit -m "feat: 英語ローカライズを投入

医学用語は既存の英文ガイドライン・論文の用語に合わせた。"
```

---

## 完了後の作業

全タスク完了後、以下を行う。

1. **Codex レビュー**（マージ直前に 1 回、`homelab/stacknest` の運用に準拠）。起動前にユーザーに確認する
2. **ドキュメント更新**: `STATUS.md`（テスト件数・完了機能）、`ROADMAP.md`（Phase 2 の進捗）、`app/dev-log.md`（機能ごとのテストケース数と検証根拠の表）
3. **公開リポジトリへの反映**: `yhi264/pocketrt` に `PocketRT/`・`PocketRTTests/`・`project.yml` を同期する。**`DEVELOPMENT_TEAM` を空にすること**（`app/docs/privacy-policy.md` の手順に従う）
4. **G2 の準備**: App Store Connect の年齢制限・App のプライバシー・テスト情報を入力し、8/28 までに β App Review へ提出する
