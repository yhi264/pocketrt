# 放治電卓 (HochiDentaku) 開発ログ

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

## 工数サマリ
| 指標 | 実測値 |
|---|---|
| 総コミット数（実装 + ドキュメント） | 4 |
| 仕様書 LOC | 322 |
| 実装計画書 LOC | 2403 |
| Swift 実装 LOC | 945 |
| Swift テスト LOC | 195 |
| プロジェクト設定 (project.yml) LOC | 41 |
| 単体テストケース数 | 19（6 スイート: BED / EQD2 / cumulative / convert × 2 mode / boundary）|
| テスト全通過 | ✅ 19/19 PASS |
| Build 結果 | ✅ BUILD SUCCEEDED on iPhone 17 / iOS 26.3 Simulator |
| 動作確認スクリーンショット | 4 枚（Disclaimer + 3 タブ）|

## コミット履歴
```
fa89369d  docs: design spec + 4-day implementation plan (2725 LOC)
904e77f8  feat: scaffold + LQCore TDD 19 tests + 23 presets
82656343  feat: TabView app + 3 tabs + Disclaimer + Shared components
a74e4bb2  docs: screenshots for JRS abstract submission
```

## 計算カーネル検証
| 機能 | テストケース数 | 検証根拠 |
|---|---|---|
| BED (LQ model) | 4 | 60Gy/30Fr → 72.0、78Gy/39Fr/α1.5 → 182.0、JCOG0403 SBRT → 105.6、骨転移単回 8Gy → 14.4 |
| EQD2 | 3 | BED 72 → 60.0、SBRT BED 105.6 → 88.0、前立腺寡分割 60Gy/20Fr/α1.5 → 77.14 |
| 多コース合算 (BED/EQD2) | 4 | 2 コース・3 コース・空配列 |
| OAR制約換算 (分割数指定) | 2 | 50/25/α3 → 10Fr ≈ 37.2、28/10/α3 → 3Fr ≈ 18.0 |
| OAR制約換算 (1回線量指定) | 2 | 50/25/α3 → d=3 で n=14 D=42、28/10/α3 → d=8 で n=2 D=16 |
| 境界・ガード | 4 | n=0、α/β=0、最大入力、最小入力 |

## 収載した日本のガイドライン準拠プリセット
- **通常分割 5 件**: 頭頸部 70/35、前立腺癌 78/39、食道癌 60/30 (JCOG0303/0909)、乳癌 50/25、GBM 60/30
- **中等度寡分割 4 件**: 前立腺 60/20 (CHHiP)、乳癌 START-B 40.05/15、Whelan/OCOG 42.56/16、FAST-Forward 26/5
- **SRT 5 件**: 脳転移SRS 20-24Gy/1Fr (RTOG90-05)、分割SRT 27/3 (JLGK0901)、30/5、聴神経腫瘍 12/1
- **SBRT 5 件**: 早期肺末梢 48/4 (JCOG0403)、中心 60/8 (JCOG0702)、肝 40/5、前立腺 36.25/5 (PACE-B)、脊椎 24/2
- **緩和 4 件**: 骨転移 8/1・20/5・30/10、全脳照射 30/10

α/β プリセット 8 件: 腫瘍 10、前立腺 1.5、乳癌 4、晩期反応 3、脊髄 2、脳幹 2、皮膚急性 10、皮膚晩期 3

## Claude Code 開発の所見

### 効率的だった点
- **計算カーネルの TDD が高速**: 19 ケース分のテスト + 実装を 1 サイクルで生成し、本物のシミュレータビルドで全通過
- **UI と ViewModel の分離が自然**: spec を渡すと SwiftUI のレイアウト + `@Observable` ViewModel をペアで一貫実装
- **依存ライブラリ追加判断を阻止**: 「依存ゼロ」を最初に宣言した結果、外部 lib に頼らない実装パターンで完結
- **Xcode プロジェクトの自動生成**: xcodegen + project.yml で .pbxproj 直接編集を回避、AI による安定生成

### 想定外だった点
- **iOS Runtime ダウンロードが必須**: Xcode 26.3 でも `xcrun simctl list runtimes` が空、`xcodebuild -downloadPlatform iOS` の事前実行が必要
- **SourceKit の偽陽性が大量**: スタンドアロン .swift 編集時に「Cannot find type」「No such module 'Testing'」等の大量診断が出るが、実ビルドでは全て解消（信号として無視）
- **進行速度**: 計画 4 日を実質 1 セッション（数時間）で完走。当初の Day 別タスク分割は AI 開発では過剰な粒度だった可能性

### 手作業介入が必要だった点
- iOS Runtime のダウンロード起動（5〜10 分の待機）
- シミュレータ上でのタブ切替（computer-use MCP 経由で代替）
- スクリーンショットの取得タイミング判断

### 今後の改善余地
- Apple Developer Program 登録 → TestFlight 配布
- 履歴機能（SwiftData）
- 教育コンテンツの統合
- van Herk マージン、SBRT 品質指標、TCP/NTCP、治療中断補正
- 英語ローカライズ
- Apple Watch / Lock Screen ウィジェット
- JASTRO/JSMP との非公式連携（プリセット出典の協議）
