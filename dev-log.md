# 放治電卓 (HochiDentaku) 開発ログ

## マイルストーン
| 日付 | イベント |
|---|---|
| 2026-05-24 | プロジェクト開始、spec / plan 作成 |
| 2026-05-25 | MVP 4 タブ実装完了、テスト 32/32 通過、JRS 抄録投稿、論文初稿 + 整合性検証 |
| 2026-07-31 | JRS 秋季臨床大会 2026 演題採択（ポスター、2026-09-11〜13 旭川）を受け、開発再開 |
| 2026-07-31 | アプリ名を PocketRT に確定・全リネーム |
| 2026-07-31 | `upcomingEntries` の off-by-one 回帰テストを追加、テスト 32 → 38 件（9 スイート）全通過 |
| 2026-07-31 | Apple Developer Program 登録、App Store Connect にアプリ登録 |
| 2026-07-31 | プライバシーポリシー公開（https://yhi264.github.io/pocketrt/ ） |
| 2026-07-31 | **G1 達成**: TestFlight 内部テストで開発者本人の iPhone に配布完了 |

> 投稿後の続行手順は `../playbooks/resume-development.md`、`../STATUS.md`、`../ROADMAP.md` を参照。

## 開発期間
2026-05-24 〜 2026-05-25（実質 1 セッション、計画 4 日を 3 日前倒し）

## 開発環境
- **AI 支援**: Claude Code Opus 4.7 (1M context), Anthropic API
- **開発マシン**: macOS, Xcode 26.3 (Build 17C529)
- **対象**: iOS Simulator (iPhone 17, iOS 26.3)
- **開発者**: Y. Hiraki（放射線治療医、Swift/SwiftUI 既習）
- **外部依存ライブラリ**: ゼロ（Swift 標準 + SwiftUI のみ）

## ワークフロー
superpowers v5.1.0 プラグインに基づく 3 段階:
1. `brainstorming` — 要件と設計の対話的確定（市場調査込）
2. `writing-plans` — 25 タスクの bite-sized 実装計画（コード/コマンド完備、合計 2403 LOC）
3. `executing-plans` — TDD による計算カーネル先行、UI 後続

初期 4 タブ MVP 完成後、ユーザーフィードバックで Tab 4 (スケジュール) と OAR 表示精度の追加対応を即時実施。

## 工数サマリ
| 指標 | 実測値 |
|---|---|
| 総コミット数（実装 + ドキュメント） | 8 |
| 仕様書 LOC | 322 |
| 実装計画書 LOC | 2403 |
| Swift 実装 LOC | 1,647（20 ファイル）|
| Swift テスト LOC | 359（2 ファイル）|
| プロジェクト設定 (project.yml) LOC | 41 |
| 単体テストケース数 | 32（8 スイート、2026-05-25 時点）→ 38（9 スイート、2026-07-31 時点。upcomingEntries 回帰テスト追加）|
| テスト全通過 | ✅ 38/38 PASS（2026-07-31 時点）|
| Build 結果 | ✅ BUILD SUCCEEDED on iPhone 17 / iOS 26.3 Simulator |
| 動作確認スクリーンショット | 6 枚（Disclaimer + 4 タブ + Schedule 進捗）|

### 実装機能（Tab 単位。Phase 2b で 5 タブに）
| Tab | 機能 | 主要ファイル |
|---|---|---|
| 1 計算 | BED / EQD2 単純計算 + プリセット適用 + 計算式表示 | SimpleCalcView + ViewModel |
| 2 合算 | 最大 3 コースの BED/EQD2 累積、再照射注意喚起 | MultiCourseView + ViewModel |
| 3 換算 | OAR 制約の分割数換算（分割数指定 / 1回線量指定 2モード） | OARConversionView + ViewModel |
| 4 予定 | 線量分割 + 開始日 → 終了予定日・今日進捗・直近14日スケジュール、日本祝日対応、個別オーバーライド可 | ScheduleView + ViewModel + ScheduleCalculator + HolidayProvider |

## コミット履歴
```
fa89369d  docs: design spec + 4-day implementation plan (2725 LOC)
904e77f8  feat: scaffold + LQCore TDD 19 tests + 23 presets
82656343  feat: TabView app + 3 tabs + Disclaimer + Shared components
a74e4bb2  docs: screenshots for JRS abstract submission
43db3f50  docs: dev-log metrics and JRS autumn 2026 abstract draft
b3a959ec  fix: OAR conversion total dose to 2 decimal places
6670f5dc  feat: HolidayProvider + ScheduleCalculator (TDD 13 cases)
0b367379  feat: Schedule tab (Tab 4) — treatment scheduling
```

## 計算カーネル検証（104 テストケース / 18 スイート）
| 機能 | テストケース数 | 検証根拠 |
|---|---|---|
| BED (LQ model) | 4 | 60Gy/30Fr → 72.0、78Gy/39Fr/α1.5 → 182.0、JCOG0403 SBRT → 105.6、骨転移単回 8Gy → 14.4 |
| EQD2 | 3 | BED 72 → 60.0、SBRT BED 105.6 → 88.0、前立腺寡分割 60Gy/20Fr/α1.5 → 77.14 |
| 多コース合算 (BED/EQD2) | 4 | 2 コース・3 コース・空配列 |
| OAR制約換算 (分割数指定) | 2 | 50/25/α3 → 10Fr ≈ 37.2、28/10/α3 → 3Fr ≈ 18.0 |
| OAR制約換算 (1回線量指定) | 2 | 50/25/α3 → d=3 で n=14 D=42、28/10/α3 → d=8 で n=2 D=16 |
| 境界・ガード | 4 | n=0、α/β=0、最大入力、最小入力 |
| JapaneseHolidaysProvider | 5 | 元日・平日・振替休日・国民の休日・カバー範囲外 |
| ScheduleCalculator | 8 | 平日のみ 5Fr / 30Fr、週末ON、祝日休止、overrideOn/overrideOff、進捗判定、0Fr |
| ScheduleViewModel.upcomingEntries（2026-07-31 追加） | 6 | 初日 Fr1、3日目開始の off-by-one 回帰、土日休止、祝日休止、未来開始日、clock 注入による startDate 初期値 |
| **Citation データ整合性**（Phase 2b） | 14 | 全プリセットが出典を持つ／pmid・doi・unsourcedNote のいずれか必須／id 一意／中心型肺が JROSG10-1（JCOG0702 でない）／食道癌が JCOG0303+JCOG0909 の2件／慣用扱いに一次文献を付けない／結果への帰属が値の一致で消え戻る |
| **SBRT 品質指標**（Phase 2b） | 16 | CI(RTOG)=1.2・CI(Paddick)=0.675・HI(RTOG)=1.25・HI(ICRU-83)=7/48・R50%=4.5・GI=3.75・D2cm=50.0（すべて手計算）／0 や負の分母で nil／物理的に矛盾する入力5種の検出／**非有限（inf）を指標として返さない** |
| **RTOG 判定表**（Phase 2b） | 11 | 表11行の転記（原典 PDF と逐字照合）／PTV 28.0cc の線形補間（22.0 と 34.0 の中点＝相加平均）／範囲外は nil で外挿しない／境界は `<` で厳密判定（none と等しい値は minor）／誤植補正後の D2cm 列が単調増加 |
| **月グリッド生成**（Phase 2b） | 8 | 2026-08 は土曜始まり31日／09 は火曜始まり30日／10 は木曜始まり31日／2028-02 は29日・2026-02 は28日／年またぎ／monthCount≤0 は空 |
| **品質指標 ViewModel**（Phase 2b） | 10 | 基準入力で7指標＋3判定／分割数不整合・表範囲外・矛盾入力・プロトコル未選択で判定抑止／「入力不足」と「適用範囲外」の分類／V50%欠落が他指標を巻き込まない／**inf・1e309 を受け付けない** |
| **ローカライズ構造**（Phase 2b） | 3 | PresetCategory の id が ASCII の安定キー／displayName と id が別／全カテゴリにプリセットが存在 |
| **祝日データ範囲**（Phase 2b） | +1 | coveredYears が収録データの実際の最小・最大年（2024〜2030）と一致 |

## 収載した日本のガイドライン準拠プリセット
- **通常分割 5 件**: 頭頸部 70/35、前立腺癌 78/39、食道癌 60/30 (JCOG0303/0909)、乳癌 50/25、GBM 60/30
- **中等度寡分割 4 件**: 前立腺 60/20 (CHHiP)、乳癌 START-B 40.05/15、Whelan/OCOG 42.56/16、FAST-Forward 26/5
- **SRT 5 件**: 脳転移SRS 20-24Gy/1Fr (RTOG90-05)、分割SRT 27/3 (JLGK0901)、30/5、聴神経腫瘍 12/1
- **SBRT 5 件**: 早期肺末梢 48/4 (JCOG0403)、中心 60/8 (JCOG0702)、肝 40/5、前立腺 36.25/5 (PACE-B)、脊椎 24/2
- **緩和 4 件**: 骨転移 8/1・20/5・30/10、全脳照射 30/10

α/β プリセット 8 件: 腫瘍 10、前立腺 1.5、乳癌 4、晩期反応 3、脊髄 2、脳幹 2、皮膚急性 10、皮膚晩期 3

## 祝日データ
- 内閣府 syukujitsu.csv 準拠の **2024-2030 約140件** をハードコード（振替休日・国民の休日・春分/秋分含む）
- `HolidayProvider` プロトコルで抽象化、Phase 2 で holidays-jp.github.io API / EventKit に差し替え可能な設計

## Claude Code 開発の所見

### 効率的だった点
- **計算カーネルの TDD が高速**: 32 ケース分のテスト + 実装を数サイクルで生成し、本物のシミュレータビルドで全通過
- **UI と ViewModel の分離が自然**: spec を渡すと SwiftUI のレイアウト + `@Observable` ViewModel をペアで一貫実装
- **依存ライブラリ追加判断を阻止**: 「依存ゼロ」を最初に宣言した結果、外部 lib に頼らない実装パターンで完結
- **Xcode プロジェクトの自動生成**: xcodegen + project.yml で .pbxproj 直接編集を回避、AI による安定生成
- **フィードバック反映が即時**: 「OAR は小数2桁」「Schedule 機能追加」など追加要望に対し brainstorming → 実装 → 検証 → コミットを数往復で完了
- **ハイブリッド抽象化**: HolidayProvider プロトコル化により MVP は ハードコード、Phase 2 で API 実装に差し替え可能な設計を初期実装で確保

### 想定外だった点
- **iOS Runtime ダウンロードが必須**: Xcode 26.3 でも `xcrun simctl list runtimes` が空、`xcodebuild -downloadPlatform iOS` の事前実行が必要
- **SourceKit の偽陽性が大量**: スタンドアロン .swift 編集時に「Cannot find type」「No such module 'Testing'」等の大量診断が出るが、実ビルドでは全て解消（信号として無視）
- **進行速度**: 計画 4 日を実質 1 セッション（数時間）で完走、追加機能 2 件も同セッションで吸収。当初の Day 別タスク分割は AI 開発では過剰な粒度だった可能性
- **upcomingEntries の off-by-one**: 累積カウンタ式で実装したため今日の Fr 番号が +1 ずれた。日付ごとに `fractionsCompleted` を直接呼ぶ形にリファクタして解消（シミュレータ目視で発見）。2026-07-31 に時刻注入を導入して単体テスト 5 件を追加し、回帰を検出できる状態にした

### 手作業介入が必要だった点
- iOS Runtime のダウンロード起動（5〜10 分の待機）
- シミュレータ上でのタブ切替・スクロール（computer-use MCP 経由で代替）
- スクリーンショットの取得タイミング判断
- 通知センター overlay が click をブロックする問題への対処（`killall NotificationCenter` で回避）
- Disclaimer モーダルのバイパス（`PlistBuddy` で `@AppStorage` の値を直接設定）

### 今後の改善余地
- 履歴機能（SwiftData）
- 教育コンテンツの統合
- van Herk マージン、SBRT 品質指標、TCP/NTCP、治療中断補正
- 英語ローカライズ
- Apple Watch / Lock Screen ウィジェット
- JASTRO/JSMP との非公式連携（プリセット出典の協議）
- スケジュール機能の Phase 2: holidays-jp.github.io API / EventKit 差し替え、月表示カレンダー UI、PDF/CSV 出力

## 改名の経緯（2026-07-31）

開発時の仮称「放治電卓」から `PocketRT` へ変更した。理由は 2 点。

1. 「電卓」が単機能を示唆し、スケジュール機能や今後の拡張と整合しない
2. 「放治」は放射線治療科の外（技師・看護師・他科）に通じない内輪の略語であり、他施設への配布と英文誌投稿に適さない

命名候補の重複確認により RTKit（Apple の組み込み RTOS と同名）、Radikit（Cisco RADKit および Berkeley Lab の放射線データ解析ソフト Radkit と衝突）、DoseKit（App Store に同名アプリが実在）を却下した。詳細は `docs/superpowers/specs/2026-07-31-pocketrt-phase2-design.md` §4.1 を参照。
