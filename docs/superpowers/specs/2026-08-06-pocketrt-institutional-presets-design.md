# PocketRT 自施設プリセット（D1）設計仕様

**日付**: 2026-08-06
**バックログ**: 順位 1「プロトコル定義をユーザーが設定できるようにする」
**ゴール**: 施設ごとの線量分割プロトコルを利用者が登録し、内蔵プリセットと区別された形で使えるようにする。あわせて、出典の状態を 3 段階で表せるようにする。

---

## 1. 背景

### 1.1 何を解きたいのか

内蔵プリセットは代表的なレジメンを収録しているが、施設ごとのプロトコルはそれと一致するとは限らない。どの疾患のどの照射部位にどれだけの線量分割を用いるかは施設が定めており、日常的に使うのはそちらである。

ROADMAP に記録していた当初の想定は「品質指標の逸脱判定表（RTOG 0813/0915）を差し替えられるようにする」であったが、実際の要望は**線量分割プリセット**の方だった。判定表のカスタマイズは切り離し、実使用で必要になってから判断する。

### 1.2 なぜ設計が難しいか

内蔵プリセットは一次文献と一体で意味を持つ。利用者が登録したレジメンには出典がない。両者が区別なく並ぶと、**自分で入れた値を文献に裏付けられたものと取り違える**。

この問題には既存の対処がある。一次文献を同定できなかったプリセットには `Citation.unsourcedNote` で「特定の一次文献に基づかない」と明示している。本設計はその思想を延長する。

### 1.3 出典の 3 段階が必要になった経緯

2026-08-06 に全プリセットを JASTRO 放射線治療計画ガイドライン 2020 と照合した（`app/docs/data-sources.md` §B4、§B5）。その結果、出典未特定としていた項目のうち 4 件がガイドラインに明記されていることが確認された。

現在の `Citation` は一次文献の有無でしか区別できない。

```swift
var hasPrimarySource: Bool { pmid != nil || doi != nil }
```

ガイドラインは追跡可能な出典であり、版と章を書けば読者が確かめられる。これを「根拠不明」と同じ扱いで表示するのは不正確である。

---

## 2. 出典の 3 段階

### 2.1 モデル

`Citation` に `guidelineNote` を足し、状態を計算プロパティで表す。

```swift
enum SourceKind: Sendable {
    case primary      // pmid または doi がある
    case guideline    // ガイドラインに明記されている
    case unsourced    // 根拠を同定できていない
}

extension Citation {
    var kind: SourceKind {
        if pmid != nil || doi != nil { return .primary }
        if guidelineNote != nil { return .guideline }
        return .unsourced
    }
}
```

`hasPrimarySource` は既存の呼び出し元があるため残し、`kind` を追加する形にする。

### 2.2 表示

| 状態 | 表示 | 色 |
|---|---|---|
| `primary` | 書誌情報 ＋ PMID ＋ リンク（現行のまま） | 標準 |
| `guideline` | ガイドライン名と版、章、該当する記載 | 標準（副次色） |
| `unsourced` | 「特定の一次文献に基づかない」旨 | オレンジ |

`guideline` をオレンジにしない。オレンジは「根拠を確かめられていない」ことの印であり、ガイドラインは確かめられる。

### 2.3 対象の 4 件

`data-sources.md` §B4.2 の照合結果に基づき、次を `guideline` に変える。

| Citation | 対象プリセット | ガイドラインの記載 |
|---|---|---|
| `nccnHeadNeck` を改め `jastroHeadNeck` | 頭頸部根治 70/35 | 頭頸部の章「70 Gy/35 回/7 週の通常分割照射が標準分割照射法である」 |
| `jastroProstate` | 前立腺癌根治 78/39 | 泌尿器の章「IMRT の場合には 74〜78 Gy が用いられることが多い」 |
| `breastConventional` を改め `jastroBreast` | 乳癌温存術後 50/25 | 胸部の章「通常分割照射（50 Gy/25 回/35 日）」 |
| `conventionalRegimen` から分離し `jastroWholeBrain` を新設 | 全脳照射 30/10 | 緩和の章「全脳照射では、30 Gy/10 回/2 週が標準的である」 |
| `conventionalRegimen` から分離し `jastroAcoustic` を新設 | 聴神経腫瘍 12/1 | 中枢神経の章「SRS：辺縁線量 12〜13 Gy で行われることが多く」 |

`conventionalRegimen` は分離後に参照元がなくなるため削除する。

**前立腺癌根治には注記を添える。** ガイドラインの当該文は総線量しか述べておらず、**分割数（39 回）はそこから確認できない**。1 回 2 Gy とすれば 39 回になるという関係を注記に書き、根拠の範囲を偽らない。

---

## 3. 自施設プリセット

### 3.1 モデル

内蔵とは別の型にする。出典を持ちえないことが型に現れる。

```swift
struct InstitutionalPreset: Identifiable, Codable, Sendable, Hashable {
    let id: String            // UUID().uuidString
    var name: String          // "前立腺癌根治"
    var totalDose: Double
    var fractions: Int
    var alphaBeta: Double?    // nil なら選択時に α/β を変更しない
    var note: String?         // "同時併用化療あり" 等
    var createdAt: Date

    /// 表示用: "60 Gy / 20 Fr"
    var regimenLabel: String { ... }   // FractionationPreset と同じ書式
}
```

`name` と `note` は `String` である。利用者が入力した実行時データであり翻訳対象ではない。

`alphaBeta` を任意にするのは、プロトコルが α/β を定めていない場合に値を入れさせると、**存在しない臨床的判断をアプリが作り出す**ためである。推測で出典を埋めないのと同じ原則による。

### 3.2 内蔵プリセットの安定キー

内蔵プリセットの非表示状態を保存するには、再起動をまたいで同じキーで参照できる必要がある。現在の `FractionationPreset.id` は `UUID()` の既定値で生成され、`static let all` の初期化時に決まるため**プロセスごとに変わる**。

`id` を `String` に変え、内蔵には言語非依存の安定キーを与える。`Citation` がすでに `id: String` を採っており、その先例に倣う。

```swift
struct FractionationPreset: Identifiable {
    let id: String     // "conventional_head_neck" 等
    ...
}
```

キーは英小文字とアンダースコアのみとし、部位名の日本語を使わない。`PresetCategory` の `rawValue` と同じ方針である。

### 3.3 保存

`Application Support` 配下の JSON ファイル 1 つに、自施設プリセットと非表示キーをまとめる。

```json
{
  "schemaVersion": 1,
  "presets": [ ... ],
  "hiddenBuiltInKeys": ["srt_acoustic_neuroma"]
}
```

保存先の URL を注入できる型にし、テストで実ファイルを触らずに検証する。`HolidayProvider` や時計を注入している既存の作りに合わせる。

```swift
struct InstitutionalPresetStore {
    init(fileURL: URL)
    func load() throws -> InstitutionalPresetData
    func save(_ data: InstitutionalPresetData) throws
}
```

**iCloud 同期は行わない。** プライバシーポリシーが「本アプリはネットワーク通信を行いません。すべての計算は端末内で完結します」と明言しており、これを守る。

### 3.4 一覧での見せ方

`PresetSheet` と `CitationListView` の両方で、**先頭に「自施設のプロトコル」節**を置く。内蔵の 5 分類とは分けるため、自施設プリセットにカテゴリは持たせない。節が分かれていること自体が出典の有無の区別になる。

自施設プリセットが 1 件もないときは節ごと出さない。

`CitationListView` では各件に「**出典なし。利用者が登録**」をオレンジで表示する。一次文献を同定できなかった内蔵プリセットと同じ見せ方であり、既存の作りに乗る。見出しは「プリセットの出典」のまま変えない。

この画面は、アプリが何を根拠にしているかを利用者が確かめる場所である。自施設プリセットを隠すと、実際に選べるレジメンの一部が点検対象から外れ、**一覧がアプリの根拠を過大に示す**。

### 3.5 編集画面

`PresetSheet` のツールバーに「編集」を置き、そこから開く。1 画面で次を行う。

- 自施設プリセットの追加・編集・削除
- 内蔵プリセットの非表示切り替え
- 書き出し・読み込み

**内蔵プリセットの値は編集できない。** 内蔵は出典と一体で意味を持ち、線量を書き換えれば出典を表示したまま中身が別物になる。編集画面では線量と分割数を読み取り専用で表示し、トグルだけを操作できるようにして、編集できないことが見て分かる状態にする。

### 3.6 書き出しと読み込み

`ShareLink` で JSON を書き出し、`fileImporter` で読み込む。ネットワークは介さない。

読み込みは **id が一致するものは上書き、それ以外は追加**とし、既存を消さない。`schemaVersion` が未知の場合は読み込まず、理由を表示する。非表示設定も一緒に運ぶ。

### 3.7 入力の検証

| 項目 | 範囲 | 未入力 |
|---|---|---|
| 名前 | 1〜40 文字。空白のみは不可 | 不可 |
| 総線量 | 0.1〜200 Gy | 不可 |
| 分割数 | 1〜99 | 不可 |
| α/β | 0.5〜30 Gy | 可（選択時に α/β を変更しない） |
| メモ | 0〜100 文字 | 可 |

数値は `Double(_:)` の結果が有限であることを確認する。`Double("inf")` や `Double("1e309")` は `+∞` を返し、`> 0` の判定を通過する。既存の `PlanQualityViewModel` が同じ理由で `isFinite` を確認している。

同名の登録は禁止しない。「前立腺癌根治（高リスク）」と「前立腺癌根治（中リスク）」のように似た名前を使う施設があるためである。

---

## 4. 影響範囲

| ファイル | 変更 |
|---|---|
| `Core/Models.swift` | `FractionationPreset.id` を `String` に。`InstitutionalPreset` を追加 |
| `Core/Presets.swift` | 内蔵 18 件に安定キーを付与 |
| `Core/Citation.swift` | `guidelineNote` と `SourceKind` を追加 |
| `Core/Citations.swift` | 4 件を `guideline` に。`conventionalRegimen` を分離・削除 |
| `Core/InstitutionalPresetStore.swift` | 新規 |
| `Shared/PresetSheet.swift` | 自施設節、編集への導線 |
| `Features/Reference/CitationListView.swift` | 自施設節、3 段階の表示 |
| `Features/Preset/PresetEditorView.swift` | 新規（編集画面） |
| `Features/Preset/PresetEditorViewModel.swift` | 新規（検証と永続化の仲介） |

`PresetSheet` は計算・予定・合算の 3 画面から使われており、自施設プリセットは自動的に 3 画面すべてに出る。

---

## 5. テスト

| # | 内容 |
|---|---|
| 1 | 保存と読み込みの往復で内容が一致する |
| 2 | 壊れた JSON を読んでも落ちず、既存データを壊さない |
| 3 | 未知の `schemaVersion` を読み込まず、理由を返す |
| 4 | **非表示キーが store の再生成をまたいで保持される**（`id` が `UUID` のままだと壊れる箇所） |
| 5 | 書き出しと読み込みの往復で自施設プリセットと非表示設定が一致する |
| 6 | 読み込みで既存が消えない（id 一致は上書き、それ以外は追加） |
| 7 | 検証がすべての境界で正しく働く。`inf` と `1e309` を弾く |
| 8 | `alphaBeta` が nil のプリセットを選んでも α/β が変わらない |
| 9 | 内蔵プリセットの安定キーが一意で、英小文字とアンダースコアのみ |
| 10 | `Citation.kind` が 3 状態を正しく返す |
| 11 | `Citations.all` が定義済みの全件を列挙している（過去に `jlgk0901` が漏れていた） |

---

## 6. 扱わないこと

- **内蔵プリセットの値の編集**：出典と中身の対応が壊れる
- **品質指標の判定表のカスタマイズ**：別の設計課題として切り離す
- **iCloud 同期**：プライバシーポリシーの記述を守る
- **並べ替え**：登録順で足りる
- **自施設プリセットのカテゴリ分類**：独立節にするため不要
- **自施設プリセットへの出典の登録**：出典を持てるようにすると、内蔵との区別が曖昧になる

---

## 7. リスク

**`FractionationPreset.id` の型変更が広く波及する。** `Identifiable` と `Hashable` の実装、`ForEach` の使用箇所が対象になる。ただし `id` を外部に保存している箇所は現状ないため、移行データの互換性は問題にならない。

**安定キーの付与は手作業であり、取り違えると非表示が別のプリセットに効く。** テスト 9 で一意性を確認するが、キーと部位の対応そのものは目視で確かめる必要がある。

**編集画面が肥大しやすい。** 追加・編集・削除・非表示・書き出し・読み込みを 1 画面に置くため、実装時に見通しが悪くなったら画面を分ける。
