# 放治電卓 (HochiDentaku) — iOS MVP 設計書

- **作成日**: 2026-05-24
- **目的**: 放射線治療領域の基本計算（BED/EQD2 + 多コース合算 + OAR制約換算）を行う iOS アプリの MVP を 4 日間で開発し、開発成果を JRS 秋季臨床大会の演題抄録（締切 2026-05-28）に含める
- **位置付け**: 学会発表ターゲットの MVP。市場投下ではなく「臨床医による Claude Code ゼロコード開発の実証」が主目的

## 1. ゴールと非ゴール

### ゴール（4日以内に達成）
- iOS Simulator で動作する SwiftUI アプリ（iOS 18+）
- BED/EQD2 単純計算、最大3コース合算、OAR 制約の分割数換算が動く
- 日本のガイドラインに基づく線量分割プリセット 23 件を内蔵
- 抄録用スクリーンショット 3 枚以上（各タブ）が取得可能
- 単体テスト（計算コア）が通る

### 非ゴール（Phase 2 以降）
- TestFlight / App Store 配布（Apple Developer 未登録のためシミュレータ動作のみ）
- 履歴・保存機能（SwiftData）
- 多言語化（日本語のみ）
- Apple Watch / ロックスクリーンウィジェット / Shortcuts 連携
- 教育コンテンツ（公式解説、典型例集）
- 再照射の回復係数（recovery factor）の自動適用 — 注意喚起テキスト表示のみ
- van Herk マージン計算、SBRT 品質指標（CI/HI/R50%/D2cm）、TCP/NTCP、治療中断補正

## 2. アーキテクチャ

**案A: TabView + 3 独立計算機**（承認済）

```
HochiDentakuApp (TabView)
├── SimpleCalcView     # Tab 1: 単純計算
├── MultiCourseView    # Tab 2: 多コース合算
└── OARConversionView  # Tab 3: OAR制約換算
```

共通計算カーネル `LQCore`（純粋関数）が3画面で共有される。

## 3. プロジェクト構造

```
clinical/projects/rtcalc-ios/
├── HochiDentaku.xcodeproj
├── HochiDentaku/
│   ├── HochiDentakuApp.swift        # @main, TabView ルート
│   ├── Core/
│   │   ├── LQCore.swift             # LQ 計算純粋関数
│   │   ├── Models.swift             # CalcInput, Course, ConversionTarget
│   │   └── Presets.swift            # α/β プリセット, 線量分割プリセット
│   ├── Features/
│   │   ├── SimpleCalc/
│   │   │   ├── SimpleCalcView.swift
│   │   │   └── SimpleCalcViewModel.swift
│   │   ├── MultiCourse/
│   │   │   ├── MultiCourseView.swift
│   │   │   └── MultiCourseViewModel.swift
│   │   └── OARConversion/
│   │       ├── OARConversionView.swift
│   │       └── OARConversionViewModel.swift
│   ├── Shared/
│   │   ├── NumberField.swift        # 数値入力共通コンポーネント
│   │   ├── ResultCard.swift         # 結果表示共通カード
│   │   ├── PresetSheet.swift        # プリセット選択シート
│   │   ├── AlphaBetaPicker.swift    # α/β 早見表メニュー
│   │   └── DisclaimerView.swift     # 初回起動時の免責表示
│   └── Resources/
│       ├── Localizable.xcstrings    # 日本語のみ
│       └── Assets.xcassets          # アプリアイコン、カラー
├── HochiDentakuTests/
│   └── LQCoreTests.swift            # 計算コアの単体テスト
└── docs/
    └── superpowers/specs/2026-05-24-rt-calc-app-design.md
```

## 4. 技術スタック

| 項目 | 選択 | 理由 |
|---|---|---|
| iOS Deployment Target | iOS 18.0+ | Xcode 26.3 の標準、Swift Testing が安定 |
| 言語 | Swift 6 | デフォルト |
| UI | SwiftUI（UIKit 非使用） | 単一スタイル、最小コード |
| State 管理 | `@Observable` macro | iOS 17+ の新方式、軽量 |
| 永続化 | なし（MVP）／`@AppStorage` のみ | Disclaimer 同意フラグ用 |
| テスト | Swift Testing | XCTest 後継、iOS 18 標準 |
| 依存ライブラリ | なし | 標準フレームワークのみ |
| ビルド | Xcode 26.3 + iOS Simulator | コードサイニング不要 |

## 5. 計算カーネル `LQCore`

### 5.1 数式

- `BED = n · d · (1 + d / (α/β))`、ここで `d = D / n`
- `EQD2 = BED / (1 + 2 / (α/β))`
- 多コース合算: `Σ BED`、`Σ EQD2`（単純加算、回復係数は適用しない）
- OAR換算（分割数指定）: 同等 BED を満たす新分割数での D を二次方程式から逆算

  ```
  d_b = [-1 + √(1 + 4·BED/(n_b·(α/β)))] · (α/β) / 2
  D_b = n_b · d_b
  ```

### 5.2 API

```swift
struct LQCore {
    static func bed(totalDose: Double, fractions: Int, alphaBeta: Double) -> Double
    static func eqd2(bed: Double, alphaBeta: Double) -> Double

    static func cumulativeBED(courses: [Course]) -> Double
    static func cumulativeEQD2(courses: [Course]) -> Double

    static func convertConstraint(
        sourceDose: Double, sourceFractions: Int, alphaBeta: Double,
        target: ConversionTarget
    ) -> ConversionResult
}

struct Course: Hashable, Identifiable {
    let id = UUID()
    var totalDose: Double
    var fractions: Int
    var alphaBeta: Double
}

enum ConversionTarget {
    case fractions(Int)            // 新分割数を指定 → D_b
    case dosePerFraction(Double)   // 新 d を指定 → 必要 n と D_b
}

struct ConversionResult {
    let totalDose: Double
    let dosePerFraction: Double
    let fractions: Int
    let bed: Double
    let eqd2: Double
}
```

### 5.3 入力検証（ViewModel 層）

| 入力 | 許容範囲 | 違反時 |
|---|---|---|
| 総線量 D | 0.1 ~ 200 Gy | 計算ボタン無効化、赤字メッセージ |
| 分割数 n | 1 ~ 99 | 同上 |
| α/β | 0.5 ~ 30 Gy | 同上 |
| 1回線量 d (OAR換算用) | 0.1 ~ 30 Gy | 同上 |
| 計算結果 BED | <1000 Gy の警告 | 「入力を確認してください」黄色アラート |

`LQCore` 本体は純粋数学のみ、エラーは投げない。検証は ViewModel が担う。

## 6. α/β プリセット（早見表メニュー）

| 組織 | α/β | 主用途 |
|---|---|---|
| 腫瘍（一般） | 10 | デフォルト |
| 前立腺癌 | 1.5 | 低 α/β 腫瘍 |
| 乳癌 | 4 | 寡分割計算 |
| 晩期反応組織（一般） | 3 | OAR 既定 |
| 脊髄 | 2 | |
| 脳幹 | 2 | |
| 皮膚（急性） | 10 | |
| 皮膚（晩期） | 3 | |

## 7. 線量分割プリセット（23件、5カテゴリ）

UI: 入力欄上の「📋 プリセットから選ぶ」ボタンから bottom sheet を起動。タップで D・n・α/β（腫瘍想定値）を自動入力。

### 7.1 通常分割（α/β=10）
| 部位 | レジメン | 出典 |
|---|---|---|
| 頭頸部根治 | 70 Gy / 35 Fr | NCCN H&N |
| 前立腺癌根治 | 78 Gy / 39 Fr | JASTRO 前立腺癌GL |
| 食道癌根治 | 60 Gy / 30 Fr | JCOG0303/0909 |
| 乳癌温存術後 | 50 Gy / 25 Fr | 従来標準 |
| Glioblastoma | 60 Gy / 30 Fr | Stupp |

### 7.2 中等度寡分割
| 部位 | レジメン | 出典 |
|---|---|---|
| 前立腺癌中等度寡分割 | 60 Gy / 20 Fr | CHHiP |
| 乳癌寡分割 (START-B) | 40.05 Gy / 15 Fr | START-B |
| 乳癌寡分割 (Whelan/OCOG) | 42.56 Gy / 16 Fr | Whelan 2010 |
| 乳癌超寡分割 (FAST-Forward) | 26 Gy / 5 Fr | FAST-Forward |

### 7.3 SRT（頭蓋内）
| 部位 | レジメン | 出典 |
|---|---|---|
| 脳転移 SRS（単発・標準） | 20 Gy / 1 Fr | RTOG90-05 |
| 脳転移 SRS（単発・高線量） | 24 Gy / 1 Fr | RTOG90-05 |
| 脳転移 分割SRT | 27 Gy / 3 Fr | JLGK0901 |
| 脳転移 分割SRT | 30 Gy / 5 Fr | |
| 聴神経腫瘍 | 12 Gy / 1 Fr | |

### 7.4 SBRT（体幹部）
| 部位 | レジメン | 出典 |
|---|---|---|
| 早期肺癌 末梢 | 48 Gy / 4 Fr | JCOG0403 |
| 早期肺癌 中心 | 60 Gy / 8 Fr | JCOG0702 |
| 肝SBRT | 40 Gy / 5 Fr | |
| 前立腺SBRT | 36.25 Gy / 5 Fr | PACE-B |
| 脊椎転移SBRT | 24 Gy / 2 Fr | |

### 7.5 緩和
| 部位 | レジメン | 出典 |
|---|---|---|
| 骨転移 シングル | 8 Gy / 1 Fr | Bone Pain Trial |
| 骨転移 中等回数 | 20 Gy / 5 Fr | |
| 骨転移 マルチ | 30 Gy / 10 Fr | |
| 全脳照射 | 30 Gy / 10 Fr | |

**プリセット表示時の注釈**:
> プリセットは代表的なレジメン例の参考表示です。施設プロトコル・最新ガイドラインを必ず参照してください。

## 8. UI レイアウト

### Tab 1: 単純計算
入力: 総線量、分割数、α/β。結果カードに `d`, `BED`, `EQD2` を表示。「計算式を見る」を折りたたみで併設。

### Tab 2: 多コース合算
コース1〜3を縦に並べ、各コースに「プリセット選択」「削除」。下部に Σ BED と Σ EQD2 のカード。再照射の注意喚起テキスト常設。

### Tab 3: OAR制約換算
元の制約（線量・分割数・α/β）と換算条件（分割数指定 or 1回線量指定）を縦に配置、下に換算結果カード。α/β は「晩期反応(3)」をデフォルトに。

### 共通UI ルール
- `TextField` + `.keyboardType(.decimalPad)`、単位を右側にラベル表示
- 入力エラーはフィールド下に赤字、計算結果カードを灰色化
- Dark Mode はシステム自動追従
- 添字 α/β は `Text("Gy") + Text("\(αβ)").baselineOffset(-4).font(.caption2)` で実装

## 9. 安全と免責

### 初回起動時の Disclaimer
- フルスクリーンモーダル
- 内容: 「教育・参考目的であり、臨床判断は施設プロトコルと最新ガイドラインに従う」
- 「同意して開始」ボタン
- `@AppStorage("hasAcceptedDisclaimer")` で記録、2回目以降はスキップ
- 設定タブは MVP では作らない（再表示は App 削除で）

### 多コース合算タブの追加警告
「再照射では回復係数（recovery factor）を考慮する必要があります。本計算は単純加算であり、再照射計画には用いないでください」を常時表示。

### 規制上の位置付け
治療判断を直接行わない計算機能のみのため、薬機法上の医療機器に該当しない設計。免責とユーザー責任を規約で明示。

## 10. テスト戦略

### 単体テスト（必須・Swift Testing）
`LQCoreTests.swift` で以下を網羅:

- BED の代表値検証（60/30/α10 → BED=72, EQD2=60 など）
- EQD2 の代表値検証
- 多コース合算（2/3 コース）
- OAR 換算（分割数指定モード・1回線量指定モード）
- 境界値（α/β=0.5, 30、n=1, 99、D=0.1, 200）
- 既知の臨床例（前立腺寡分割 60/20 α/β=1.5 → 計算結果が文献値と一致するか）

参考検証データソース: Joiner & van der Kogel "Basic Clinical Radiobiology" 5th ed., Fowler 1989, JASTRO ガイドライン記載例。

### 手動テスト（スクリーンショット取得時）
- 3 タブそれぞれで代表ケース入力 → 結果妥当性確認
- Disclaimer モーダル表示確認
- Dark Mode 切替で視認性確認
- iPhone 15/16/17 のいずれかシミュレータで確認

### CI なし（4日 MVP のため）
Phase 2 で GitHub Actions による build + test 自動化を検討。

## 11. タイムライン（4日、2026-05-24 〜 2026-05-28）

| 日 | タスク | 成果物 |
|---|---|---|
| **Day 1 (5/25)** | Xcode プロジェクト初期化、`LQCore` 実装＋単体テスト、Models / Presets 定義 | テスト通過、計算コア完成 |
| **Day 2 (5/26)** | Tab 1 (単純計算) + Tab 2 (多コース) 実装、共通コンポーネント（NumberField, ResultCard, PresetSheet） | 2 タブ動作 |
| **Day 3 (5/27)** | Tab 3 (OAR換算) 実装、DisclaimerView、α/β プリセット組み込み、スクリーンショット取得 | 全機能完成、抄録図 3枚 |
| **Day 4 (5/28)** | UI 微調整、テスト追加、開発工数記録の集計、抄録最終稿執筆と投稿 | 抄録投稿、開発工数 metrics |

### Buffer 戦略
- Day 1 が遅延 → Tab 2 を MVP 外（多コース合算をシンプルなコース 2 のみに縮退）
- Day 2 が遅延 → Tab 3 を MVP 外（OAR 換算を Phase 2 へ）、抄録に「実装中」と記載

## 12. 抄録向け定量データの記録

開発過程で以下を毎日記録（`projects/rtcalc-ios/dev-log.md`）:

- 各日の作業開始・終了時刻、実作業時間
- Claude Code への入力プロンプト数、出力受け入れ率
- 累計コード行数（Swift LOC、`cloc` 等で計測）
- ビルド回数、成功率
- Xcode 上での手作業 vs Claude Code 自動生成の割合（粗い見積もり）
- Claude API 課金額（Anthropic console から取得）

これらが抄録「結果」セクションの定量的バックボーンになる。

## 13. リスクと対応

| リスク | 影響 | 対応 |
|---|---|---|
| Xcode プロジェクト生成（コマンドライン）が想定外に複雑 | Day 1 遅延 | 最悪 Xcode GUI で初期化、以後 Claude Code で編集のみ |
| Swift Testing の挙動が安定しない | テスト不完了 | XCTest にフォールバック |
| SwiftUI の `@Observable` で予期せぬ再描画 | パフォーマンス問題 | `@State` に降格 |
| プリセット 23 件の出典精査に時間がかかる | Day 1-2 圧迫 | 第一版は本仕様書のリストをそのまま採用、Day 4 に最終確認 |
| iOS Simulator のスクリーンショット解像度が抄録要件不一致 | 抄録図不適合 | iPhone 17 Pro Max 6.9inch 解像度（@3x）で取得、必要なら macOS で縮小 |
| Apple Developer 未登録のためアイコン未署名 | 配布不可 | MVP はシミュレータ前提、Phase 2 で登録 |

## 14. Phase 2 候補（抄録投稿後）

1. Apple Developer 登録 → TestFlight 配布
2. SwiftData による履歴保存
3. 教育コンテンツ（公式解説、典型例、α/β 参考文献リンク）
4. van Herk マージン計算、SBRT 品質指標、TCP/NTCP
5. 英語ローカライズ
6. Apple Watch / Lock Screen ウィジェット
7. JASTRO/JSMP との非公式連携（ガイドライン引用許諾）

## 15. 参考文献

- Fowler JF. The linear-quadratic formula and progress in fractionated radiotherapy. Br J Radiol 1989;62:679-694.
- Joiner MC, van der Kogel AJ (eds.). Basic Clinical Radiobiology, 5th ed. CRC Press, 2018.
- JASTRO ガイドライン各種（前立腺癌、乳癌、IMRT 物理技術等）
- JCOG プロトコル（0403, 0702, 0303, 0909 等）
- RTOG 90-05（SRS 線量）
- START-B, FAST-Forward, CHHiP, PACE-B, Whelan 2010 等の主要寡分割試験
