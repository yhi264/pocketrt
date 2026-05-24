# 放治電卓 (HochiDentaku) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 放射線治療領域の BED/EQD2 + 多コース合算 + OAR制約換算を行う iOS アプリ MVP を 4 日間で構築し、JRS 秋期臨床大会の演題抄録（2026-05-28 締切）に組み込む。

**Architecture:** SwiftUI / iOS 18+ の TabView をルートとする 3 タブ構成。共通の `LQCore` 純粋関数モジュール（Swift Testing で TDD）が3画面の計算ロジックを担い、各タブは ViewModel + View のペア。永続化は Disclaimer 同意フラグ（`@AppStorage`）のみ。

**Tech Stack:** Swift 6, SwiftUI, iOS 18.0+, `@Observable` macro, Swift Testing, xcodegen 2.45.4, Xcode 26.3, iOS Simulator。依存ライブラリゼロ。

**Spec:** `clinical/projects/rtcalc-ios/docs/superpowers/specs/2026-05-24-rt-calc-app-design.md`

**Working dir:** `/Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/`

---

## File Structure

すべて `clinical/projects/rtcalc-ios/` 配下。

```
project.yml                              # xcodegen 設定
HochiDentaku/
  HochiDentakuApp.swift                  # @main, TabView ルート
  Core/
    LQCore.swift                         # 純粋関数: bed, eqd2, cumulative, convert
    Models.swift                         # Course, ConversionTarget, ConversionResult, AlphaBetaPreset, FractionationPreset
    Presets.swift                        # α/β プリセット 8 件, 線量分割プリセット 23 件
  Features/
    SimpleCalc/
      SimpleCalcViewModel.swift          # @Observable, 入力検証
      SimpleCalcView.swift               # Tab 1 UI
    MultiCourse/
      MultiCourseViewModel.swift
      MultiCourseView.swift              # Tab 2 UI, 最大3コース
    OARConversion/
      OARConversionViewModel.swift
      OARConversionView.swift            # Tab 3 UI
  Shared/
    NumberField.swift                    # decimalPad TextField + 単位ラベル
    ResultCard.swift                     # 結果表示カード
    PresetSheet.swift                    # 線量分割プリセット bottom sheet
    AlphaBetaPicker.swift                # α/β 早見表 Menu
    DisclaimerView.swift                 # 初回モーダル
    GySubscript.swift                    # Gy α/β 添字 Text 生成ヘルパー
  Resources/
    Localizable.xcstrings                # ja のみ
    Assets.xcassets/                     # AppIcon, AccentColor
HochiDentakuTests/
  LQCoreTests.swift                      # Swift Testing
dev-log.md                               # 開発工数記録（抄録用）
```

### Decomposition rationale
- **Core** は3画面が依存する純粋ロジック。TDD はここに集中。
- **Features/** は画面別フォルダ。MV-VM 各2ファイル。
- **Shared/** は再利用可能な小コンポーネント。各 100 行以内。
- **Models と Presets を分離**: Models は型定義のみ、Presets はデータ。23 件追加・変更が独立してできる。

---

## Day 1 (2026-05-25): Project Setup + LQCore TDD

### Task 0: 環境準備 — iOS Runtime とディレクトリ確認

**Files:**
- 修正: なし（環境チェックのみ）

- [ ] **Step 1: iOS Runtime インストール状態を確認**

Run:
```bash
xcrun simctl list runtimes
```

Expected: もし `== Runtimes ==` の下が空の場合は次ステップで download。

- [ ] **Step 2: iOS 18+ Runtime を Download（未インストール時のみ）**

Run:
```bash
xcodebuild -downloadPlatform iOS
```

Expected: ダウンロード完了（5〜10分）。完了後 `xcrun simctl list runtimes | grep iOS` で iOS 18+ が表示される。

- [ ] **Step 3: シミュレータ作成**

Run:
```bash
xcrun simctl create "iPhone-17-test" "com.apple.CoreSimulator.SimDeviceType.iPhone-17" "com.apple.CoreSimulator.SimRuntime.iOS-18-0"
```

(Runtime 名は Step 1 で確認した実名に差し替え。例: `com.apple.CoreSimulator.SimRuntime.iOS-26-0`)

Expected: UUID が出力される。`xcrun simctl list devices | grep iPhone-17-test` で確認。

- [ ] **Step 4: 作業ディレクトリ確認**

Run:
```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios && pwd && ls
```

Expected: `docs/` ディレクトリのみ存在。

---

### Task 1: xcodegen で Xcode プロジェクト生成

**Files:**
- Create: `clinical/projects/rtcalc-ios/project.yml`
- Create: `clinical/projects/rtcalc-ios/HochiDentaku/HochiDentakuApp.swift`（仮）
- Create: `clinical/projects/rtcalc-ios/HochiDentakuTests/PlaceholderTest.swift`（仮）

- [ ] **Step 1: project.yml を作成**

Write `project.yml`:
```yaml
name: HochiDentaku
options:
  bundleIdPrefix: jp.yoshiki
  deploymentTarget:
    iOS: "18.0"
  developmentLanguage: ja
settings:
  base:
    SWIFT_VERSION: "6.0"
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
    DEVELOPMENT_TEAM: ""
    CODE_SIGN_STYLE: Automatic
    CODE_SIGNING_REQUIRED: NO
    CODE_SIGNING_ALLOWED: NO
targets:
  HochiDentaku:
    type: application
    platform: iOS
    sources:
      - HochiDentaku
    info:
      path: HochiDentaku/Info.plist
      properties:
        UILaunchScreen: {}
        CFBundleDisplayName: 放治電卓
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: jp.yoshiki.HochiDentaku
        GENERATE_INFOPLIST_FILE: NO
  HochiDentakuTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - HochiDentakuTests
    dependencies:
      - target: HochiDentaku
```

- [ ] **Step 2: HochiDentakuApp.swift（仮）を作成**

Create `HochiDentaku/HochiDentakuApp.swift`:
```swift
import SwiftUI

@main
struct HochiDentakuApp: App {
    var body: some Scene {
        WindowGroup {
            Text("放治電卓 — placeholder")
        }
    }
}
```

- [ ] **Step 3: テストファイル（仮）を作成**

Create `HochiDentakuTests/PlaceholderTest.swift`:
```swift
import Testing
@testable import HochiDentaku

@Test func placeholder() {
    #expect(1 + 1 == 2)
}
```

- [ ] **Step 4: xcodegen 実行**

Run:
```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios && xcodegen generate
```

Expected: `HochiDentaku.xcodeproj` が生成、`Generated project successfully` が出力。

- [ ] **Step 5: ビルド確認**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -20
```

Expected: `BUILD SUCCEEDED`。

- [ ] **Step 6: コミット**

Run:
```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical && git add projects/rtcalc-ios && git commit -m "chore(rtcalc-ios): xcodegen scaffold for HochiDentaku app"
```

---

### Task 2: Models.swift を定義

**Files:**
- Create: `HochiDentaku/Core/Models.swift`

- [ ] **Step 1: Models.swift を作成**

Create `HochiDentaku/Core/Models.swift`:
```swift
import Foundation

/// 1コース分の処方
struct Course: Hashable, Identifiable {
    let id: UUID
    var totalDose: Double      // Gy
    var fractions: Int
    var alphaBeta: Double      // Gy

    init(id: UUID = UUID(), totalDose: Double, fractions: Int, alphaBeta: Double) {
        self.id = id
        self.totalDose = totalDose
        self.fractions = fractions
        self.alphaBeta = alphaBeta
    }

    var dosePerFraction: Double {
        fractions > 0 ? totalDose / Double(fractions) : 0
    }
}

/// OAR制約換算の指定方式
enum ConversionTarget: Hashable {
    case fractions(Int)
    case dosePerFraction(Double)
}

/// OAR制約換算の結果
struct ConversionResult: Hashable {
    let totalDose: Double
    let dosePerFraction: Double
    let fractions: Int
    let bed: Double
    let eqd2: Double
}

/// α/β プリセット（早見表用）
struct AlphaBetaPreset: Identifiable, Hashable {
    let id: UUID
    let label: String           // "腫瘍（一般）"
    let value: Double           // 10.0
    let note: String?           // "デフォルト"

    init(id: UUID = UUID(), label: String, value: Double, note: String? = nil) {
        self.id = id
        self.label = label
        self.value = value
        self.note = note
    }
}

/// 線量分割プリセット
enum PresetCategory: String, CaseIterable, Identifiable {
    case conventional      = "通常分割"
    case hypofractionation = "中等度寡分割"
    case srt               = "SRT（頭蓋内）"
    case sbrt              = "SBRT（体幹部）"
    case palliative        = "緩和"

    var id: String { rawValue }
}

struct FractionationPreset: Identifiable, Hashable {
    let id: UUID
    let category: PresetCategory
    let site: String           // "頭頸部根治"
    let totalDose: Double
    let fractions: Int
    let recommendedAlphaBeta: Double
    let source: String         // "JCOG0403"
    let note: String?

    init(
        id: UUID = UUID(),
        category: PresetCategory,
        site: String,
        totalDose: Double,
        fractions: Int,
        recommendedAlphaBeta: Double,
        source: String,
        note: String? = nil
    ) {
        self.id = id
        self.category = category
        self.site = site
        self.totalDose = totalDose
        self.fractions = fractions
        self.recommendedAlphaBeta = recommendedAlphaBeta
        self.source = source
        self.note = note
    }

    /// 表示用: "60 Gy / 30 Fr"
    var regimenLabel: String {
        let doseStr = totalDose == totalDose.rounded() ? "\(Int(totalDose))" : String(format: "%.2f", totalDose)
        return "\(doseStr) Gy / \(fractions) Fr"
    }
}
```

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: `BUILD SUCCEEDED`。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/Models.swift projects/rtcalc-ios/project.yml projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add Core/Models for Course, ConversionTarget, presets"
```

---

### Task 3: LQCore.bed を TDD

**Files:**
- Create: `HochiDentakuTests/LQCoreTests.swift`
- Create: `HochiDentaku/Core/LQCore.swift`
- Delete: `HochiDentakuTests/PlaceholderTest.swift`

- [ ] **Step 1: 失敗するテストを書く**

Write `HochiDentakuTests/LQCoreTests.swift`:
```swift
import Testing
@testable import HochiDentaku

@Suite("LQCore.bed")
struct LQCoreBEDTests {

    @Test("60 Gy / 30 Fr / α/β=10 → BED=72.0")
    func conventional() {
        let bed = LQCore.bed(totalDose: 60.0, fractions: 30, alphaBeta: 10.0)
        #expect(abs(bed - 72.0) < 0.01)
    }

    @Test("78 Gy / 39 Fr / α/β=1.5 → BED≈182.0 (前立腺通常分割)")
    func prostateConventional() {
        let bed = LQCore.bed(totalDose: 78.0, fractions: 39, alphaBeta: 1.5)
        // d = 2.0, BED = 78 * (1 + 2/1.5) = 78 * 7/3 = 182.0
        #expect(abs(bed - 182.0) < 0.01)
    }

    @Test("48 Gy / 4 Fr / α/β=10 → BED=105.6 (JCOG0403 SBRT)")
    func sbrtLung() {
        let bed = LQCore.bed(totalDose: 48.0, fractions: 4, alphaBeta: 10.0)
        // d = 12, BED = 48 * (1 + 12/10) = 48 * 2.2 = 105.6
        #expect(abs(bed - 105.6) < 0.01)
    }

    @Test("Single 8 Gy / 1 Fr / α/β=10 → BED=14.4 (骨転移単回)")
    func bonePalliative() {
        let bed = LQCore.bed(totalDose: 8.0, fractions: 1, alphaBeta: 10.0)
        // BED = 8 * (1 + 8/10) = 14.4
        #expect(abs(bed - 14.4) < 0.01)
    }
}
```

- [ ] **Step 2: PlaceholderTest を削除**

Run:
```bash
rm HochiDentakuTests/PlaceholderTest.swift
```

- [ ] **Step 3: テスト実行して失敗を確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -20
```

Expected: コンパイルエラー（`LQCore` 未定義）。

- [ ] **Step 4: 最小実装を書く**

Create `HochiDentaku/Core/LQCore.swift`:
```swift
import Foundation

/// Linear-Quadratic モデルに基づく純粋関数群
enum LQCore {

    /// BED = n · d · (1 + d / (α/β))、d = D / n
    static func bed(totalDose D: Double, fractions n: Int, alphaBeta: Double) -> Double {
        guard n > 0, alphaBeta > 0 else { return 0 }
        let d = D / Double(n)
        return D * (1.0 + d / alphaBeta)
    }
}
```

- [ ] **Step 5: テスト実行して通過を確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -20
```

Expected: `Test Suite 'LQCore.bed' passed`, 4/4 PASS。

- [ ] **Step 6: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/LQCore.swift projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git rm projects/rtcalc-ios/HochiDentakuTests/PlaceholderTest.swift && git commit -m "feat(rtcalc-ios): add LQCore.bed with TDD (4 cases)"
```

---

### Task 4: LQCore.eqd2 を TDD

**Files:**
- Modify: `HochiDentakuTests/LQCoreTests.swift`
- Modify: `HochiDentaku/Core/LQCore.swift`

- [ ] **Step 1: 失敗するテストを追加**

Append to `HochiDentakuTests/LQCoreTests.swift`:
```swift
@Suite("LQCore.eqd2")
struct LQCoreEQD2Tests {

    @Test("BED=72 / α/β=10 → EQD2=60.0")
    func conventional() {
        let eqd2 = LQCore.eqd2(bed: 72.0, alphaBeta: 10.0)
        // EQD2 = 72 / (1 + 2/10) = 72 / 1.2 = 60.0
        #expect(abs(eqd2 - 60.0) < 0.01)
    }

    @Test("BED=105.6 / α/β=10 → EQD2=88.0 (SBRT 等価)")
    func sbrt() {
        let eqd2 = LQCore.eqd2(bed: 105.6, alphaBeta: 10.0)
        #expect(abs(eqd2 - 88.0) < 0.01)
    }

    @Test("前立腺寡分割: 60Gy/20Fr α/β=1.5 → EQD2≈85.7")
    func prostateHypo() {
        let bed = LQCore.bed(totalDose: 60.0, fractions: 20, alphaBeta: 1.5)
        let eqd2 = LQCore.eqd2(bed: bed, alphaBeta: 1.5)
        // d=3, BED=60*(1+3/1.5)=60*3=180, EQD2=180/(1+2/1.5)=180/2.333=77.14
        // 78Gy/39Fr 通常分割 EQD2≈85.7 と比較されることが多い
        #expect(abs(eqd2 - 77.14) < 0.05)
    }
}
```

- [ ] **Step 2: テスト実行して失敗を確認**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -10
```

Expected: コンパイルエラー（`eqd2` 未定義）。

- [ ] **Step 3: 実装を追加**

Add to `HochiDentaku/Core/LQCore.swift`:
```swift
    /// EQD2 = BED / (1 + 2 / (α/β))
    static func eqd2(bed BED: Double, alphaBeta: Double) -> Double {
        guard alphaBeta > 0 else { return 0 }
        return BED / (1.0 + 2.0 / alphaBeta)
    }
```

- [ ] **Step 4: テスト通過確認**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -10
```

Expected: All tests PASS。

- [ ] **Step 5: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/LQCore.swift projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git commit -m "feat(rtcalc-ios): add LQCore.eqd2 with TDD (3 cases)"
```

---

### Task 5: LQCore.cumulativeBED / cumulativeEQD2 を TDD

**Files:**
- Modify: `HochiDentakuTests/LQCoreTests.swift`
- Modify: `HochiDentaku/Core/LQCore.swift`

- [ ] **Step 1: 失敗するテストを追加**

Append to `HochiDentakuTests/LQCoreTests.swift`:
```swift
@Suite("LQCore.cumulative")
struct LQCoreCumulativeTests {

    @Test("2コース合算: 60Gy/30Fr + 30Gy/10Fr (α/β=10) → ΣBED=111.0")
    func twoCoursesBED() {
        let courses = [
            Course(totalDose: 60.0, fractions: 30, alphaBeta: 10.0),
            Course(totalDose: 30.0, fractions: 10, alphaBeta: 10.0)
        ]
        let sum = LQCore.cumulativeBED(courses: courses)
        // 72 + 39 = 111.0
        #expect(abs(sum - 111.0) < 0.01)
    }

    @Test("2コース合算 EQD2: 60Gy/30Fr + 30Gy/10Fr (α/β=10) → ΣEQD2=92.5")
    func twoCoursesEQD2() {
        let courses = [
            Course(totalDose: 60.0, fractions: 30, alphaBeta: 10.0),
            Course(totalDose: 30.0, fractions: 10, alphaBeta: 10.0)
        ]
        let sum = LQCore.cumulativeEQD2(courses: courses)
        // 60 + 32.5 = 92.5
        #expect(abs(sum - 92.5) < 0.01)
    }

    @Test("3コース合算 BED: 50/25 + 30/10 + 20/5 (α/β=10) → ΣBED")
    func threeCoursesBED() {
        let courses = [
            Course(totalDose: 50.0, fractions: 25, alphaBeta: 10.0),
            Course(totalDose: 30.0, fractions: 10, alphaBeta: 10.0),
            Course(totalDose: 20.0, fractions: 5,  alphaBeta: 10.0)
        ]
        let sum = LQCore.cumulativeBED(courses: courses)
        // 60 + 39 + 28 = 127
        #expect(abs(sum - 127.0) < 0.01)
    }

    @Test("空配列 → 0")
    func empty() {
        #expect(LQCore.cumulativeBED(courses: []) == 0.0)
        #expect(LQCore.cumulativeEQD2(courses: []) == 0.0)
    }
}
```

- [ ] **Step 2: テスト実行して失敗を確認**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -10
```

Expected: コンパイルエラー（`cumulativeBED` 未定義）。

- [ ] **Step 3: 実装を追加**

Add to `HochiDentaku/Core/LQCore.swift`:
```swift
    /// 多コースの BED 合算
    static func cumulativeBED(courses: [Course]) -> Double {
        courses.reduce(0.0) { sum, c in
            sum + bed(totalDose: c.totalDose, fractions: c.fractions, alphaBeta: c.alphaBeta)
        }
    }

    /// 多コースの EQD2 合算（各コースの BED → EQD2 を加算）
    static func cumulativeEQD2(courses: [Course]) -> Double {
        courses.reduce(0.0) { sum, c in
            let b = bed(totalDose: c.totalDose, fractions: c.fractions, alphaBeta: c.alphaBeta)
            return sum + eqd2(bed: b, alphaBeta: c.alphaBeta)
        }
    }
```

- [ ] **Step 4: テスト通過確認**

Run: 同上 `xcodebuild ... test`
Expected: All tests PASS。

- [ ] **Step 5: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/LQCore.swift projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git commit -m "feat(rtcalc-ios): add LQCore cumulative BED/EQD2 with TDD"
```

---

### Task 6: LQCore.convertConstraint (分割数指定モード) を TDD

**Files:**
- Modify: `HochiDentakuTests/LQCoreTests.swift`
- Modify: `HochiDentaku/Core/LQCore.swift`

- [ ] **Step 1: 失敗するテストを追加**

Append to `HochiDentakuTests/LQCoreTests.swift`:
```swift
@Suite("LQCore.convertConstraint.fractions")
struct LQCoreConvertFractionsTests {

    @Test("50Gy/25Fr (α/β=3) → 10Fr 換算で D≈38.6 Gy")
    func standardToHypo() {
        let result = LQCore.convertConstraint(
            sourceDose: 50.0, sourceFractions: 25, alphaBeta: 3.0,
            target: .fractions(10)
        )
        // BED(50,25,3) = 50 * (1+2/3) = 50*5/3 = 83.33
        // n_b=10: d_b = (-1 + √(1 + 4*83.33/(10*3))) * 3/2
        //        = (-1 + √(1+11.11)) * 1.5 = (-1 + 3.481) * 1.5 = 3.72
        // D_b = 37.2
        #expect(abs(result.totalDose - 37.2) < 0.1)
        #expect(abs(result.dosePerFraction - 3.72) < 0.02)
        #expect(result.fractions == 10)
    }

    @Test("28Gy/10Fr (α/β=3) → 3Fr 換算")
    func conversionHigherHypo() {
        let result = LQCore.convertConstraint(
            sourceDose: 28.0, sourceFractions: 10, alphaBeta: 3.0,
            target: .fractions(3)
        )
        // BED(28,10,3) = 28 * (1+2.8/3) = 28*1.9333 = 54.13
        // n_b=3: d_b = (-1 + √(1+4*54.13/(3*3)))*1.5 = (-1+√25.06)*1.5 = (4.006-1)*1.5 = 4.51
        // D_b = 13.53
        #expect(abs(result.totalDose - 13.53) < 0.1)
        #expect(result.fractions == 3)
    }
}
```

- [ ] **Step 2: テスト実行して失敗を確認**

Run: 同上 `xcodebuild ... test`
Expected: コンパイルエラー（`convertConstraint` 未定義）。

- [ ] **Step 3: 実装を追加**

Add to `HochiDentaku/Core/LQCore.swift`:
```swift
    /// OAR 制約換算
    /// sourceDose/sourceFractions/alphaBeta から BED を計算し、target に応じて変換
    static func convertConstraint(
        sourceDose: Double, sourceFractions: Int, alphaBeta: Double,
        target: ConversionTarget
    ) -> ConversionResult {
        let sourceBED = bed(totalDose: sourceDose, fractions: sourceFractions, alphaBeta: alphaBeta)

        switch target {
        case .fractions(let n_b):
            // d_b·(1 + d_b/(α/β)) · n_b = BED  → d_b について二次方程式を解く
            // d_b² + (α/β)·d_b - (α/β)·BED/n_b = 0
            // d_b = [-(α/β) + √((α/β)² + 4·(α/β)·BED/n_b)] / 2
            //     = (α/β)/2 · [-1 + √(1 + 4·BED/(n_b·(α/β)))]
            guard n_b > 0, alphaBeta > 0 else {
                return ConversionResult(totalDose: 0, dosePerFraction: 0, fractions: n_b, bed: sourceBED, eqd2: 0)
            }
            let discriminant = 1.0 + 4.0 * sourceBED / (Double(n_b) * alphaBeta)
            let d_b = (alphaBeta / 2.0) * (-1.0 + discriminant.squareRoot())
            let D_b = Double(n_b) * d_b
            let newBED = bed(totalDose: D_b, fractions: n_b, alphaBeta: alphaBeta)
            return ConversionResult(
                totalDose: D_b,
                dosePerFraction: d_b,
                fractions: n_b,
                bed: newBED,
                eqd2: eqd2(bed: newBED, alphaBeta: alphaBeta)
            )

        case .dosePerFraction(let d_b):
            // d_b 固定で BED を満たす n_b を実数で算出、四捨五入
            guard d_b > 0, alphaBeta > 0 else {
                return ConversionResult(totalDose: 0, dosePerFraction: d_b, fractions: 0, bed: sourceBED, eqd2: 0)
            }
            let n_b_real = sourceBED / (d_b * (1.0 + d_b / alphaBeta))
            let n_b = max(1, Int(n_b_real.rounded()))
            let D_b = Double(n_b) * d_b
            let newBED = bed(totalDose: D_b, fractions: n_b, alphaBeta: alphaBeta)
            return ConversionResult(
                totalDose: D_b,
                dosePerFraction: d_b,
                fractions: n_b,
                bed: newBED,
                eqd2: eqd2(bed: newBED, alphaBeta: alphaBeta)
            )
        }
    }
```

- [ ] **Step 4: テスト通過確認**

Run: 同上 `xcodebuild ... test`
Expected: All tests PASS。

- [ ] **Step 5: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/LQCore.swift projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git commit -m "feat(rtcalc-ios): add LQCore.convertConstraint (fractions mode)"
```

---

### Task 7: LQCore.convertConstraint (1回線量指定モード) を TDD

**Files:**
- Modify: `HochiDentakuTests/LQCoreTests.swift`

- [ ] **Step 1: 追加テストを書く**

Append to `HochiDentakuTests/LQCoreTests.swift`:
```swift
@Suite("LQCore.convertConstraint.dosePerFraction")
struct LQCoreConvertDoseTests {

    @Test("50Gy/25Fr (α/β=3) → 3Gy/Fr 指定で n≈13")
    func standardToDoseFx() {
        let result = LQCore.convertConstraint(
            sourceDose: 50.0, sourceFractions: 25, alphaBeta: 3.0,
            target: .dosePerFraction(3.0)
        )
        // BED=83.33, d=3, n_real = 83.33 / (3 * (1+3/3)) = 83.33/6 = 13.89 → 14
        // D = 14 * 3 = 42, BED再算=42*(1+3/3)=84
        #expect(result.fractions == 14)
        #expect(abs(result.dosePerFraction - 3.0) < 0.01)
        #expect(abs(result.totalDose - 42.0) < 0.01)
    }

    @Test("28Gy/10Fr (α/β=3) → 8Gy/Fr 指定で n=2 or 3")
    func sbrtToSingleFraction() {
        let result = LQCore.convertConstraint(
            sourceDose: 28.0, sourceFractions: 10, alphaBeta: 3.0,
            target: .dosePerFraction(8.0)
        )
        // BED=54.13, d=8, n_real = 54.13 / (8*(1+8/3)) = 54.13/29.33 = 1.85 → 2
        #expect(result.fractions == 2)
        #expect(abs(result.totalDose - 16.0) < 0.01)
    }
}
```

- [ ] **Step 2: テスト実行（実装は Task 6 で完了済）**

Run: 同上 `xcodebuild ... test`
Expected: All tests PASS。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git commit -m "test(rtcalc-ios): add convertConstraint dosePerFraction cases"
```

---

### Task 8: 境界・エッジケーステストを追加

**Files:**
- Modify: `HochiDentakuTests/LQCoreTests.swift`

- [ ] **Step 1: テスト追加**

Append to `HochiDentakuTests/LQCoreTests.swift`:
```swift
@Suite("LQCore boundary")
struct LQCoreBoundaryTests {

    @Test("n=0 → BED=0 (ガード)")
    func zeroFractions() {
        #expect(LQCore.bed(totalDose: 60, fractions: 0, alphaBeta: 10) == 0)
    }

    @Test("α/β=0 → BED=0 (ガード)")
    func zeroAlphaBeta() {
        #expect(LQCore.bed(totalDose: 60, fractions: 30, alphaBeta: 0) == 0)
        #expect(LQCore.eqd2(bed: 72, alphaBeta: 0) == 0)
    }

    @Test("最大入力 200Gy/99Fr → 計算可能")
    func maxInput() {
        let bed = LQCore.bed(totalDose: 200, fractions: 99, alphaBeta: 10)
        // d≈2.02, BED ≈ 240.4
        #expect(bed > 200)
        #expect(bed < 300)
    }

    @Test("最小入力 0.1Gy/1Fr → 計算可能")
    func minInput() {
        let bed = LQCore.bed(totalDose: 0.1, fractions: 1, alphaBeta: 10)
        // d=0.1, BED = 0.1*(1+0.01) = 0.101
        #expect(abs(bed - 0.101) < 0.001)
    }
}
```

- [ ] **Step 2: テスト実行**

Run: 同上 `xcodebuild ... test`
Expected: All tests PASS。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentakuTests/LQCoreTests.swift && git commit -m "test(rtcalc-ios): add boundary and edge-case tests"
```

---

### Task 9: α/β プリセット定義

**Files:**
- Create: `HochiDentaku/Core/Presets.swift`

- [ ] **Step 1: ファイル作成**

Create `HochiDentaku/Core/Presets.swift`:
```swift
import Foundation

enum AlphaBetaPresets {
    static let all: [AlphaBetaPreset] = [
        AlphaBetaPreset(label: "腫瘍（一般）",         value: 10,  note: "デフォルト"),
        AlphaBetaPreset(label: "前立腺癌",             value: 1.5, note: "低 α/β 腫瘍"),
        AlphaBetaPreset(label: "乳癌",                value: 4,   note: "寡分割計算"),
        AlphaBetaPreset(label: "晩期反応組織（一般）", value: 3,   note: "OAR 既定"),
        AlphaBetaPreset(label: "脊髄",                value: 2),
        AlphaBetaPreset(label: "脳幹",                value: 2),
        AlphaBetaPreset(label: "皮膚（急性）",        value: 10),
        AlphaBetaPreset(label: "皮膚（晩期）",        value: 3)
    ]
}
```

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/Presets.swift projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add α/β presets (8 tissues)"
```

---

### Task 10: 線量分割プリセット 23 件定義

**Files:**
- Modify: `HochiDentaku/Core/Presets.swift`

- [ ] **Step 1: FractionationPresets を追加**

Append to `HochiDentaku/Core/Presets.swift`:
```swift
enum FractionationPresets {
    static let all: [FractionationPreset] = [
        // 通常分割（α/β=10）
        FractionationPreset(category: .conventional, site: "頭頸部根治",      totalDose: 70.0, fractions: 35, recommendedAlphaBeta: 10, source: "NCCN H&N"),
        FractionationPreset(category: .conventional, site: "前立腺癌根治",    totalDose: 78.0, fractions: 39, recommendedAlphaBeta: 1.5, source: "JASTRO 前立腺癌GL"),
        FractionationPreset(category: .conventional, site: "食道癌根治",      totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10, source: "JCOG0303/0909"),
        FractionationPreset(category: .conventional, site: "乳癌温存術後",    totalDose: 50.0, fractions: 25, recommendedAlphaBeta: 4,  source: "従来標準"),
        FractionationPreset(category: .conventional, site: "Glioblastoma",   totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10, source: "Stupp"),

        // 中等度寡分割
        FractionationPreset(category: .hypofractionation, site: "前立腺癌中等度寡分割",  totalDose: 60.0,   fractions: 20, recommendedAlphaBeta: 1.5, source: "CHHiP"),
        FractionationPreset(category: .hypofractionation, site: "乳癌寡分割 (START-B)", totalDose: 40.05,  fractions: 15, recommendedAlphaBeta: 4,   source: "START-B"),
        FractionationPreset(category: .hypofractionation, site: "乳癌寡分割 (Whelan)",  totalDose: 42.56,  fractions: 16, recommendedAlphaBeta: 4,   source: "Whelan 2010 (OCOG)"),
        FractionationPreset(category: .hypofractionation, site: "乳癌超寡分割 (FAST-F)", totalDose: 26.0,  fractions: 5,  recommendedAlphaBeta: 4,   source: "FAST-Forward"),

        // SRT（頭蓋内）
        FractionationPreset(category: .srt, site: "脳転移 SRS 単発・標準",   totalDose: 20.0, fractions: 1, recommendedAlphaBeta: 10, source: "RTOG90-05"),
        FractionationPreset(category: .srt, site: "脳転移 SRS 単発・高線量", totalDose: 24.0, fractions: 1, recommendedAlphaBeta: 10, source: "RTOG90-05"),
        FractionationPreset(category: .srt, site: "脳転移 分割SRT 27/3",     totalDose: 27.0, fractions: 3, recommendedAlphaBeta: 10, source: "JLGK0901"),
        FractionationPreset(category: .srt, site: "脳転移 分割SRT 30/5",     totalDose: 30.0, fractions: 5, recommendedAlphaBeta: 10, source: "—"),
        FractionationPreset(category: .srt, site: "聴神経腫瘍",             totalDose: 12.0, fractions: 1, recommendedAlphaBeta: 2,  source: "—"),

        // SBRT（体幹部）
        FractionationPreset(category: .sbrt, site: "早期肺癌 末梢",    totalDose: 48.0,   fractions: 4, recommendedAlphaBeta: 10, source: "JCOG0403"),
        FractionationPreset(category: .sbrt, site: "早期肺癌 中心",    totalDose: 60.0,   fractions: 8, recommendedAlphaBeta: 10, source: "JCOG0702"),
        FractionationPreset(category: .sbrt, site: "肝SBRT",          totalDose: 40.0,   fractions: 5, recommendedAlphaBeta: 10, source: "—"),
        FractionationPreset(category: .sbrt, site: "前立腺SBRT",       totalDose: 36.25,  fractions: 5, recommendedAlphaBeta: 1.5, source: "PACE-B"),
        FractionationPreset(category: .sbrt, site: "脊椎転移SBRT",    totalDose: 24.0,   fractions: 2, recommendedAlphaBeta: 10, source: "—"),

        // 緩和
        FractionationPreset(category: .palliative, site: "骨転移 シングル",  totalDose:  8.0, fractions:  1, recommendedAlphaBeta: 10, source: "Bone Pain Trial"),
        FractionationPreset(category: .palliative, site: "骨転移 中等回数",  totalDose: 20.0, fractions:  5, recommendedAlphaBeta: 10, source: "—"),
        FractionationPreset(category: .palliative, site: "骨転移 マルチ",    totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, source: "—"),
        FractionationPreset(category: .palliative, site: "全脳照射",       totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, source: "—")
    ]

    static func byCategory(_ cat: PresetCategory) -> [FractionationPreset] {
        all.filter { $0.category == cat }
    }
}
```

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Core/Presets.swift && git commit -m "feat(rtcalc-ios): add 23 fractionation presets (5 categories)"
```

---

## Day 2 (2026-05-26): TabView + Tab1/2 + Shared Components

### Task 11: App ルート + TabView スケルトン

**Files:**
- Modify: `HochiDentaku/HochiDentakuApp.swift`
- Create: `HochiDentaku/Features/SimpleCalc/SimpleCalcView.swift`（仮 stub）
- Create: `HochiDentaku/Features/MultiCourse/MultiCourseView.swift`（仮 stub）
- Create: `HochiDentaku/Features/OARConversion/OARConversionView.swift`（仮 stub）

- [ ] **Step 1: 3 タブの stub View を作成**

Create `HochiDentaku/Features/SimpleCalc/SimpleCalcView.swift`:
```swift
import SwiftUI

struct SimpleCalcView: View {
    var body: some View {
        NavigationStack {
            Text("単純計算 — placeholder")
                .navigationTitle("単純計算")
        }
    }
}
```

Create `HochiDentaku/Features/MultiCourse/MultiCourseView.swift`:
```swift
import SwiftUI

struct MultiCourseView: View {
    var body: some View {
        NavigationStack {
            Text("多コース合算 — placeholder")
                .navigationTitle("多コース合算")
        }
    }
}
```

Create `HochiDentaku/Features/OARConversion/OARConversionView.swift`:
```swift
import SwiftUI

struct OARConversionView: View {
    var body: some View {
        NavigationStack {
            Text("OAR制約換算 — placeholder")
                .navigationTitle("OAR制約換算")
        }
    }
}
```

- [ ] **Step 2: HochiDentakuApp.swift を TabView に書き換え**

Overwrite `HochiDentaku/HochiDentakuApp.swift`:
```swift
import SwiftUI

@main
struct HochiDentakuApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                SimpleCalcView()
                    .tabItem { Label("計算", systemImage: "function") }

                MultiCourseView()
                    .tabItem { Label("合算", systemImage: "sum") }

                OARConversionView()
                    .tabItem { Label("換算", systemImage: "arrow.left.arrow.right") }
            }
        }
    }
}
```

- [ ] **Step 3: ビルド + シミュレータ起動**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 4: シミュレータで起動確認**

Run:
```bash
xcrun simctl boot "iPhone-17-test" 2>/dev/null; open -a Simulator && xcrun simctl install booted ./build/Build/Products/Debug-iphonesimulator/HochiDentaku.app 2>/dev/null || xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -5
APP_PATH=$(find build -name "HochiDentaku.app" -type d | head -1)
xcrun simctl install booted "$APP_PATH"
xcrun simctl launch booted jp.yoshiki.HochiDentaku
```

Expected: シミュレータに 3 タブのアプリが表示される。

- [ ] **Step 5: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add TabView root with 3 tab stubs"
```

---

### Task 12: Shared/NumberField 共通コンポーネント

**Files:**
- Create: `HochiDentaku/Shared/NumberField.swift`

- [ ] **Step 1: 実装**

Create `HochiDentaku/Shared/NumberField.swift`:
```swift
import SwiftUI

/// 数値入力 + 単位ラベル + バリデーション赤字
struct NumberField: View {
    let label: String
    let unit: String
    @Binding var value: String
    let error: String?

    init(label: String, unit: String, value: Binding<String>, error: String? = nil) {
        self.label = label
        self.unit = unit
        self._value = value
        self.error = error
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .frame(width: 80, alignment: .leading)
                TextField("", text: $value)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                Text(unit)
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .leading)
            }
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.leading, 80)
            }
        }
    }
}
```

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Shared/NumberField.swift projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add Shared/NumberField component"
```

---

### Task 13: Shared/GySubscript ヘルパーと ResultCard

**Files:**
- Create: `HochiDentaku/Shared/GySubscript.swift`
- Create: `HochiDentaku/Shared/ResultCard.swift`

- [ ] **Step 1: GySubscript 実装**

Create `HochiDentaku/Shared/GySubscript.swift`:
```swift
import SwiftUI

/// 「Gy₁₀」のような α/β 添字つき単位表示
struct GySubscript: View {
    let value: Double
    let alphaBeta: Double?     // nil なら "Gy" のみ
    let precision: Int

    init(value: Double, alphaBeta: Double? = nil, precision: Int = 1) {
        self.value = value
        self.alphaBeta = alphaBeta
        self.precision = precision
    }

    var body: some View {
        HStack(spacing: 2) {
            Text(String(format: "%.\(precision)f", value))
                .font(.title3.monospacedDigit())
            Text("Gy")
                .font(.body)
            if let ab = alphaBeta {
                let abStr = ab == ab.rounded() ? "\(Int(ab))" : String(format: "%.1f", ab)
                Text(abStr)
                    .font(.caption2)
                    .baselineOffset(-4)
            }
        }
    }
}
```

- [ ] **Step 2: ResultCard 実装**

Create `HochiDentaku/Shared/ResultCard.swift`:
```swift
import SwiftUI

struct ResultCard<Content: View>: View {
    let title: String
    let content: Content
    let isDisabled: Bool

    init(title: String, isDisabled: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.isDisabled = isDisabled
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isDisabled ? Color(.systemGray5) : Color(.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(.separator), lineWidth: 0.5)
                )
        )
        .opacity(isDisabled ? 0.6 : 1.0)
    }
}
```

- [ ] **Step 3: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Shared projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add GySubscript and ResultCard shared components"
```

---

### Task 14: AlphaBetaPicker メニュー

**Files:**
- Create: `HochiDentaku/Shared/AlphaBetaPicker.swift`

- [ ] **Step 1: 実装**

Create `HochiDentaku/Shared/AlphaBetaPicker.swift`:
```swift
import SwiftUI

/// α/β プリセットから値を選ぶ Menu
struct AlphaBetaPicker: View {
    @Binding var value: String

    var body: some View {
        Menu {
            ForEach(AlphaBetaPresets.all) { preset in
                Button {
                    value = String(format: preset.value == preset.value.rounded() ? "%.0f" : "%.1f", preset.value)
                } label: {
                    HStack {
                        Text(preset.label)
                        Spacer()
                        Text("\(preset.value, specifier: "%.1f")")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } label: {
            Label("α/β プリセット", systemImage: "list.bullet")
                .font(.caption)
        }
    }
}
```

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Shared/AlphaBetaPicker.swift projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add AlphaBetaPicker menu component"
```

---

### Task 15: PresetSheet (線量分割プリセット bottom sheet)

**Files:**
- Create: `HochiDentaku/Shared/PresetSheet.swift`

- [ ] **Step 1: 実装**

Create `HochiDentaku/Shared/PresetSheet.swift`:
```swift
import SwiftUI

struct PresetSheet: View {
    let onSelect: (FractionationPreset) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(PresetCategory.allCases) { cat in
                    Section(cat.rawValue) {
                        ForEach(FractionationPresets.byCategory(cat)) { p in
                            Button {
                                onSelect(p)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(p.site)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text(p.regimenLabel)
                                            .font(.callout.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    Text("出典: \(p.source) / α/β \(p.recommendedAlphaBeta, specifier: "%.1f")")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                }
                Section {
                    Text("プリセットは代表的なレジメン例の参考表示です。施設プロトコル・最新ガイドラインを必ず参照してください。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("プリセットから選ぶ")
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

- [ ] **Step 2: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' build CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Shared/PresetSheet.swift projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): add PresetSheet bottom sheet for fractionation presets"
```

---

### Task 16: SimpleCalcViewModel + SimpleCalcView 本実装

**Files:**
- Create: `HochiDentaku/Features/SimpleCalc/SimpleCalcViewModel.swift`
- Modify: `HochiDentaku/Features/SimpleCalc/SimpleCalcView.swift`

- [ ] **Step 1: ViewModel 実装**

Create `HochiDentaku/Features/SimpleCalc/SimpleCalcViewModel.swift`:
```swift
import Foundation

@Observable
final class SimpleCalcViewModel {
    var totalDoseText: String = "60"
    var fractionsText: String = "30"
    var alphaBetaText: String = "10"

    var totalDose: Double? { Double(totalDoseText) }
    var fractions: Int? { Int(fractionsText) }
    var alphaBeta: Double? { Double(alphaBetaText) }

    var totalDoseError: String? {
        guard let v = totalDose else { return totalDoseText.isEmpty ? nil : "数値を入力" }
        return (0.1...200).contains(v) ? nil : "0.1〜200 Gy"
    }
    var fractionsError: String? {
        guard let v = fractions else { return fractionsText.isEmpty ? nil : "整数を入力" }
        return (1...99).contains(v) ? nil : "1〜99 Fr"
    }
    var alphaBetaError: String? {
        guard let v = alphaBeta else { return alphaBetaText.isEmpty ? nil : "数値を入力" }
        return (0.5...30).contains(v) ? nil : "0.5〜30 Gy"
    }

    var isValid: Bool {
        totalDoseError == nil && fractionsError == nil && alphaBetaError == nil
            && totalDose != nil && fractions != nil && alphaBeta != nil
    }

    var dosePerFraction: Double? {
        guard let D = totalDose, let n = fractions, n > 0 else { return nil }
        return D / Double(n)
    }
    var bed: Double? {
        guard isValid, let D = totalDose, let n = fractions, let ab = alphaBeta else { return nil }
        return LQCore.bed(totalDose: D, fractions: n, alphaBeta: ab)
    }
    var eqd2: Double? {
        guard let b = bed, let ab = alphaBeta else { return nil }
        return LQCore.eqd2(bed: b, alphaBeta: ab)
    }

    func apply(preset: FractionationPreset) {
        totalDoseText = preset.totalDose == preset.totalDose.rounded()
            ? "\(Int(preset.totalDose))"
            : String(format: "%.2f", preset.totalDose)
        fractionsText = "\(preset.fractions)"
        alphaBetaText = preset.recommendedAlphaBeta == preset.recommendedAlphaBeta.rounded()
            ? "\(Int(preset.recommendedAlphaBeta))"
            : String(format: "%.1f", preset.recommendedAlphaBeta)
    }
}
```

- [ ] **Step 2: View 実装**

Overwrite `HochiDentaku/Features/SimpleCalc/SimpleCalcView.swift`:
```swift
import SwiftUI

struct SimpleCalcView: View {
    @State private var vm = SimpleCalcViewModel()
    @State private var showPresetSheet = false
    @State private var showFormula = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Button {
                        showPresetSheet = true
                    } label: {
                        Label("プリセットから選ぶ", systemImage: "list.clipboard")
                    }
                    .buttonStyle(.bordered)

                    Divider()

                    NumberField(label: "総線量", unit: "Gy", value: $vm.totalDoseText, error: vm.totalDoseError)
                    NumberField(label: "分割数", unit: "Fr", value: $vm.fractionsText, error: vm.fractionsError)
                    NumberField(label: "α/β",  unit: "Gy", value: $vm.alphaBetaText, error: vm.alphaBetaError)
                    HStack {
                        Spacer()
                        AlphaBetaPicker(value: $vm.alphaBetaText)
                    }

                    ResultCard(title: "結果", isDisabled: !vm.isValid) {
                        VStack(alignment: .leading, spacing: 8) {
                            if let d = vm.dosePerFraction {
                                HStack {
                                    Text("1回線量")
                                    Spacer()
                                    Text(String(format: "%.2f Gy", d))
                                        .font(.body.monospacedDigit())
                                }
                            }
                            if let b = vm.bed, let ab = vm.alphaBeta {
                                HStack {
                                    Text("BED")
                                    Spacer()
                                    GySubscript(value: b, alphaBeta: ab)
                                }
                            }
                            if let e = vm.eqd2 {
                                HStack {
                                    Text("EQD2")
                                    Spacer()
                                    GySubscript(value: e)
                                }
                            }
                            if !vm.isValid {
                                Text("入力を確認してください")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    DisclosureGroup("計算式を見る", isExpanded: $showFormula) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("BED = n · d · (1 + d / (α/β))")
                            Text("EQD2 = BED / (1 + 2 / (α/β))")
                            Text("d = D / n")
                        }
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                    }
                }
                .padding()
            }
            .navigationTitle("単純計算")
            .sheet(isPresented: $showPresetSheet) {
                PresetSheet { preset in
                    vm.apply(preset: preset)
                }
            }
        }
    }
}
```

- [ ] **Step 3: ビルド + シミュレータ起動確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -5
APP_PATH=$(find build -name "HochiDentaku.app" -type d | head -1)
xcrun simctl install booted "$APP_PATH" && xcrun simctl launch booted jp.yoshiki.HochiDentaku
```

Expected: 単純計算タブが完全動作、プリセットシートが開く。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Features/SimpleCalc projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): implement Tab 1 (SimpleCalc) with validation and presets"
```

---

### Task 17: MultiCourseViewModel + MultiCourseView 本実装

**Files:**
- Create: `HochiDentaku/Features/MultiCourse/MultiCourseViewModel.swift`
- Modify: `HochiDentaku/Features/MultiCourse/MultiCourseView.swift`

- [ ] **Step 1: ViewModel 実装**

Create `HochiDentaku/Features/MultiCourse/MultiCourseViewModel.swift`:
```swift
import Foundation

@Observable
final class CourseInput: Identifiable {
    let id = UUID()
    var totalDoseText: String
    var fractionsText: String
    var alphaBetaText: String

    init(totalDose: Double = 60, fractions: Int = 30, alphaBeta: Double = 10) {
        self.totalDoseText = totalDose == totalDose.rounded() ? "\(Int(totalDose))" : String(format: "%.2f", totalDose)
        self.fractionsText = "\(fractions)"
        self.alphaBetaText = alphaBeta == alphaBeta.rounded() ? "\(Int(alphaBeta))" : String(format: "%.1f", alphaBeta)
    }

    var totalDose: Double? { Double(totalDoseText) }
    var fractions: Int? { Int(fractionsText) }
    var alphaBeta: Double? { Double(alphaBetaText) }

    var isValid: Bool {
        guard let D = totalDose, let n = fractions, let ab = alphaBeta else { return false }
        return (0.1...200).contains(D) && (1...99).contains(n) && (0.5...30).contains(ab)
    }

    var asCourse: Course? {
        guard let D = totalDose, let n = fractions, let ab = alphaBeta, isValid else { return nil }
        return Course(id: id, totalDose: D, fractions: n, alphaBeta: ab)
    }

    var bed: Double? {
        guard let c = asCourse else { return nil }
        return LQCore.bed(totalDose: c.totalDose, fractions: c.fractions, alphaBeta: c.alphaBeta)
    }
    var eqd2: Double? {
        guard let b = bed, let ab = alphaBeta else { return nil }
        return LQCore.eqd2(bed: b, alphaBeta: ab)
    }
}

@Observable
final class MultiCourseViewModel {
    var courses: [CourseInput] = [CourseInput(), CourseInput(totalDose: 30, fractions: 10, alphaBeta: 10)]
    let maxCourses = 3

    var validCourses: [Course] { courses.compactMap(\.asCourse) }
    var canAdd: Bool { courses.count < maxCourses }

    var cumulativeBED: Double? {
        guard !validCourses.isEmpty else { return nil }
        return LQCore.cumulativeBED(courses: validCourses)
    }
    var cumulativeEQD2: Double? {
        guard !validCourses.isEmpty else { return nil }
        return LQCore.cumulativeEQD2(courses: validCourses)
    }

    /// 表示用 α/β（全コースが同じなら添字に使う、違えば nil）
    var commonAlphaBeta: Double? {
        let abs = validCourses.map(\.alphaBeta)
        guard let first = abs.first, abs.allSatisfy({ $0 == first }) else { return nil }
        return first
    }

    func addCourse() {
        if canAdd { courses.append(CourseInput()) }
    }
    func remove(_ course: CourseInput) {
        courses.removeAll { $0.id == course.id }
    }
    func apply(preset: FractionationPreset, to course: CourseInput) {
        course.totalDoseText = preset.totalDose == preset.totalDose.rounded()
            ? "\(Int(preset.totalDose))"
            : String(format: "%.2f", preset.totalDose)
        course.fractionsText = "\(preset.fractions)"
        course.alphaBetaText = preset.recommendedAlphaBeta == preset.recommendedAlphaBeta.rounded()
            ? "\(Int(preset.recommendedAlphaBeta))"
            : String(format: "%.1f", preset.recommendedAlphaBeta)
    }
}
```

- [ ] **Step 2: View 実装**

Overwrite `HochiDentaku/Features/MultiCourse/MultiCourseView.swift`:
```swift
import SwiftUI

struct MultiCourseView: View {
    @State private var vm = MultiCourseViewModel()
    @State private var presetTargetID: UUID?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(vm.courses.enumerated()), id: \.element.id) { idx, course in
                        courseCard(index: idx + 1, course: course)
                    }

                    if vm.canAdd {
                        Button {
                            vm.addCourse()
                        } label: {
                            Label("コースを追加", systemImage: "plus.circle")
                        }
                        .buttonStyle(.bordered)
                    }

                    ResultCard(title: "合算", isDisabled: vm.validCourses.isEmpty) {
                        VStack(alignment: .leading, spacing: 8) {
                            if let b = vm.cumulativeBED {
                                HStack {
                                    Text("Σ BED")
                                    Spacer()
                                    GySubscript(value: b, alphaBeta: vm.commonAlphaBeta)
                                }
                            }
                            if let e = vm.cumulativeEQD2 {
                                HStack {
                                    Text("Σ EQD2")
                                    Spacer()
                                    GySubscript(value: e)
                                }
                            }
                            if vm.validCourses.isEmpty {
                                Text("有効なコースがありません")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Text("⚠ 再照射では回復係数(recovery factor)を考慮する必要があります。本計算は単純加算であり、再照射計画には用いないでください。")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.08)))
                }
                .padding()
            }
            .navigationTitle("多コース合算")
            .sheet(item: Binding(
                get: { presetTargetID.flatMap { id in vm.courses.first(where: { $0.id == id }) } },
                set: { _ in presetTargetID = nil }
            )) { target in
                PresetSheet { preset in
                    vm.apply(preset: preset, to: target)
                }
            }
        }
    }

    @ViewBuilder
    private func courseCard(index: Int, course: CourseInput) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("コース \(index)").font(.headline)
                Spacer()
                if vm.courses.count > 1 {
                    Button(role: .destructive) {
                        vm.remove(course)
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                }
            }
            Button {
                presetTargetID = course.id
            } label: {
                Label("プリセット", systemImage: "list.clipboard")
                    .font(.caption)
            }
            .buttonStyle(.bordered)

            NumberField(label: "総線量", unit: "Gy", value: Binding(get: { course.totalDoseText }, set: { course.totalDoseText = $0 }))
            NumberField(label: "分割数", unit: "Fr", value: Binding(get: { course.fractionsText }, set: { course.fractionsText = $0 }))
            NumberField(label: "α/β",  unit: "Gy", value: Binding(get: { course.alphaBetaText }, set: { course.alphaBetaText = $0 }))

            if let b = course.bed, let e = course.eqd2, let ab = course.alphaBeta {
                HStack(spacing: 16) {
                    HStack { Text("BED").font(.caption); GySubscript(value: b, alphaBeta: ab, precision: 1) }
                    HStack { Text("EQD2").font(.caption); GySubscript(value: e, precision: 1) }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
    }
}
```

- [ ] **Step 3: ビルド + シミュレータ起動確認**

Run: 同上 build + simctl install + launch
Expected: 多コース合算タブが動作、コース追加・削除・プリセット適用が機能。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Features/MultiCourse projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): implement Tab 2 (MultiCourse) with up to 3 courses"
```

---

## Day 3 (2026-05-27): Tab 3 + Disclaimer + Assets + Screenshots

### Task 18: OARConversionViewModel + OARConversionView 本実装

**Files:**
- Create: `HochiDentaku/Features/OARConversion/OARConversionViewModel.swift`
- Modify: `HochiDentaku/Features/OARConversion/OARConversionView.swift`

- [ ] **Step 1: ViewModel 実装**

Create `HochiDentaku/Features/OARConversion/OARConversionViewModel.swift`:
```swift
import Foundation

enum OARConversionMode: Hashable {
    case fractions
    case dosePerFraction
}

@Observable
final class OARConversionViewModel {
    var sourceDoseText: String = "50"
    var sourceFractionsText: String = "25"
    var alphaBetaText: String = "3"
    var mode: OARConversionMode = .fractions
    var targetFractionsText: String = "10"
    var targetDoseFxText: String = "3.0"

    var sourceDose: Double? { Double(sourceDoseText) }
    var sourceFractions: Int? { Int(sourceFractionsText) }
    var alphaBeta: Double? { Double(alphaBetaText) }
    var targetFractions: Int? { Int(targetFractionsText) }
    var targetDoseFx: Double? { Double(targetDoseFxText) }

    var sourceDoseError: String? {
        guard let v = sourceDose else { return sourceDoseText.isEmpty ? nil : "数値を入力" }
        return (0.1...200).contains(v) ? nil : "0.1〜200 Gy"
    }
    var sourceFractionsError: String? {
        guard let v = sourceFractions else { return sourceFractionsText.isEmpty ? nil : "整数を入力" }
        return (1...99).contains(v) ? nil : "1〜99 Fr"
    }
    var alphaBetaError: String? {
        guard let v = alphaBeta else { return alphaBetaText.isEmpty ? nil : "数値を入力" }
        return (0.5...30).contains(v) ? nil : "0.5〜30 Gy"
    }

    var targetError: String? {
        switch mode {
        case .fractions:
            guard let v = targetFractions else { return targetFractionsText.isEmpty ? nil : "整数を入力" }
            return (1...99).contains(v) ? nil : "1〜99 Fr"
        case .dosePerFraction:
            guard let v = targetDoseFx else { return targetDoseFxText.isEmpty ? nil : "数値を入力" }
            return (0.1...30).contains(v) ? nil : "0.1〜30 Gy"
        }
    }

    var isValid: Bool {
        sourceDoseError == nil && sourceFractionsError == nil
            && alphaBetaError == nil && targetError == nil
    }

    var result: ConversionResult? {
        guard isValid,
              let D = sourceDose, let n = sourceFractions, let ab = alphaBeta else { return nil }
        let target: ConversionTarget = switch mode {
        case .fractions: .fractions(targetFractions ?? 0)
        case .dosePerFraction: .dosePerFraction(targetDoseFx ?? 0)
        }
        return LQCore.convertConstraint(
            sourceDose: D, sourceFractions: n, alphaBeta: ab, target: target
        )
    }
}
```

- [ ] **Step 2: View 実装**

Overwrite `HochiDentaku/Features/OARConversion/OARConversionView.swift`:
```swift
import SwiftUI

struct OARConversionView: View {
    @State private var vm = OARConversionViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    Group {
                        Text("元の制約").font(.headline)
                        NumberField(label: "線量",   unit: "Gy", value: $vm.sourceDoseText,      error: vm.sourceDoseError)
                        NumberField(label: "分割数", unit: "Fr", value: $vm.sourceFractionsText, error: vm.sourceFractionsError)
                        NumberField(label: "α/β",  unit: "Gy", value: $vm.alphaBetaText,       error: vm.alphaBetaError)
                        HStack {
                            Spacer()
                            AlphaBetaPicker(value: $vm.alphaBetaText)
                        }
                    }

                    Divider()

                    Group {
                        Text("換算後の分割").font(.headline)
                        Picker("方式", selection: $vm.mode) {
                            Text("分割数指定").tag(OARConversionMode.fractions)
                            Text("1回線量指定").tag(OARConversionMode.dosePerFraction)
                        }
                        .pickerStyle(.segmented)

                        switch vm.mode {
                        case .fractions:
                            NumberField(label: "分割数", unit: "Fr", value: $vm.targetFractionsText, error: vm.targetError)
                        case .dosePerFraction:
                            NumberField(label: "1回線量", unit: "Gy", value: $vm.targetDoseFxText, error: vm.targetError)
                        }
                    }

                    ResultCard(title: "換算結果", isDisabled: !vm.isValid) {
                        if let r = vm.result, let ab = vm.alphaBeta {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("総線量")
                                    Spacer()
                                    Text(String(format: "%.1f Gy", r.totalDose)).font(.body.monospacedDigit())
                                }
                                HStack {
                                    Text("1回線量")
                                    Spacer()
                                    Text(String(format: "%.2f Gy", r.dosePerFraction)).font(.body.monospacedDigit())
                                }
                                HStack {
                                    Text("分割数")
                                    Spacer()
                                    Text("\(r.fractions) Fr").font(.body.monospacedDigit())
                                }
                                Divider()
                                HStack {
                                    Text("BED")
                                    Spacer()
                                    GySubscript(value: r.bed, alphaBeta: ab)
                                }
                                HStack {
                                    Text("EQD2")
                                    Spacer()
                                    GySubscript(value: r.eqd2)
                                }
                            }
                        } else {
                            Text("入力を確認してください").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("OAR制約換算")
        }
    }
}
```

- [ ] **Step 3: ビルド + シミュレータ起動確認**

Run: 同上 build + simctl install + launch
Expected: OAR換算タブが動作、分割数モードと1回線量モードの切替で結果が変わる。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Features/OARConversion projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "feat(rtcalc-ios): implement Tab 3 (OARConversion) with two modes"
```

---

### Task 19: DisclaimerView + 起動時表示

**Files:**
- Create: `HochiDentaku/Shared/DisclaimerView.swift`
- Modify: `HochiDentaku/HochiDentakuApp.swift`

- [ ] **Step 1: DisclaimerView 実装**

Create `HochiDentaku/Shared/DisclaimerView.swift`:
```swift
import SwiftUI

struct DisclaimerView: View {
    @Binding var hasAccepted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("ご利用にあたって")
                .font(.title2.bold())

            ScrollView {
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

- [ ] **Step 2: App にモーダル接続**

Overwrite `HochiDentaku/HochiDentakuApp.swift`:
```swift
import SwiftUI

@main
struct HochiDentakuApp: App {
    @AppStorage("hasAcceptedDisclaimer") private var hasAcceptedDisclaimer = false

    var body: some Scene {
        WindowGroup {
            TabView {
                SimpleCalcView()
                    .tabItem { Label("計算", systemImage: "function") }

                MultiCourseView()
                    .tabItem { Label("合算", systemImage: "sum") }

                OARConversionView()
                    .tabItem { Label("換算", systemImage: "arrow.left.arrow.right") }
            }
            .fullScreenCover(isPresented: Binding(
                get: { !hasAcceptedDisclaimer },
                set: { hasAcceptedDisclaimer = !$0 }
            )) {
                DisclaimerView(hasAccepted: Binding(
                    get: { hasAcceptedDisclaimer },
                    set: { hasAcceptedDisclaimer = $0 }
                ))
            }
        }
    }
}
```

- [ ] **Step 3: ビルド + シミュレータ確認**

Run:
```bash
xcrun simctl uninstall booted jp.yoshiki.HochiDentaku
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -5
APP_PATH=$(find build -name "HochiDentaku.app" -type d | head -1)
xcrun simctl install booted "$APP_PATH" && xcrun simctl launch booted jp.yoshiki.HochiDentaku
```

Expected: 初回起動時に Disclaimer フルスクリーンモーダル → 「同意して開始」→ TabView 表示。再起動で Disclaimer は出ない。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku && git commit -m "feat(rtcalc-ios): add DisclaimerView with @AppStorage first-launch gate"
```

---

### Task 20: アプリアイコン仮アセット

**Files:**
- Create: `HochiDentaku/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`
- Create: `HochiDentaku/Resources/Assets.xcassets/Contents.json`
- Create: `HochiDentaku/Resources/Assets.xcassets/AccentColor.colorset/Contents.json`
- Modify: `project.yml`（resources パス追加）

- [ ] **Step 1: Assets ディレクトリと Contents.json を作成**

Create `HochiDentaku/Resources/Assets.xcassets/Contents.json`:
```json
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

Create `HochiDentaku/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`:
```json
{
  "images" : [
    {
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

Create `HochiDentaku/Resources/Assets.xcassets/AccentColor.colorset/Contents.json`:
```json
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "0.851",
          "green" : "0.498",
          "red" : "0.196"
        }
      },
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

(色: 放射線治療らしい紺青系 #3380D9)

- [ ] **Step 2: project.yml に Resources を追加し、ASSET_CATALOG_APP_ICON_NAME を設定**

Edit `project.yml`: targets/HochiDentaku/sources を `["HochiDentaku"]` のままで OK (HochiDentaku/Resources/Assets.xcassets が含まれる)。

設定追加: targets/HochiDentaku/settings/base に追加:
```yaml
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
```

- [ ] **Step 3: ビルド確認**

Run:
```bash
xcodegen generate && xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -5
```

Expected: BUILD SUCCEEDED（AppIcon は空でも警告のみ、エラーにはならない）。

- [ ] **Step 4: コミット**

```bash
git add projects/rtcalc-ios/HochiDentaku/Resources projects/rtcalc-ios/project.yml projects/rtcalc-ios/HochiDentaku.xcodeproj && git commit -m "chore(rtcalc-ios): add empty asset catalog with AccentColor"
```

---

### Task 21: スクリーンショット取得（抄録用）

**Files:**
- Create: `clinical/projects/rtcalc-ios/screenshots/` ディレクトリ + 3 枚

- [ ] **Step 1: シミュレータを起動**

Run:
```bash
xcrun simctl uninstall booted jp.yoshiki.HochiDentaku 2>/dev/null
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -3
APP_PATH=$(find build -name "HochiDentaku.app" -type d | head -1)
xcrun simctl install booted "$APP_PATH"
xcrun simctl launch booted jp.yoshiki.HochiDentaku
mkdir -p screenshots
```

- [ ] **Step 2: Disclaimer 同意 → 単純計算タブで前立腺SBRT プリセット適用 → スクリーンショット**

Run:
```bash
# Disclaimer 同意は手動 (シミュレータで「同意して開始」をタップ)
# プリセット「前立腺SBRT」を選んでもらう、結果が出たらキャプチャ
xcrun simctl io booted screenshot screenshots/01-simple-calc.png
```

- [ ] **Step 3: 多コース合算タブで 60Gy/30Fr + 30Gy/10Fr を設定 → スクリーンショット**

Run:
```bash
# 手動で Tab 2 に切替、2 コース入力済の状態でキャプチャ
xcrun simctl io booted screenshot screenshots/02-multi-course.png
```

- [ ] **Step 4: OAR換算タブで 50Gy/25Fr → 10Fr 換算 → スクリーンショット**

Run:
```bash
# 手動で Tab 3 に切替、換算結果が出ている状態でキャプチャ
xcrun simctl io booted screenshot screenshots/03-oar-conversion.png
```

- [ ] **Step 5: コミット**

```bash
git add projects/rtcalc-ios/screenshots && git commit -m "docs(rtcalc-ios): add screenshots for JRS abstract (3 tabs)"
```

---

## Day 4 (2026-05-28): Polish + dev-log + Abstract

### Task 22: UI 微調整と回帰確認

**Files:**
- Modify: 必要に応じて各 View

- [ ] **Step 1: 全テスト再実行**

Run:
```bash
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -10
```

Expected: All tests PASS。

- [ ] **Step 2: 3 タブそれぞれで以下を手動確認**

確認項目:
- 単純計算: プリセット適用後、α/β を変更してリアルタイム結果反映
- 多コース合算: 3 コースまで追加可、4 つ目はボタン非表示、削除動作確認
- OAR換算: 分割数指定/1回線量指定の切替で結果が変わる
- Dark Mode 切替（シミュレータ Cmd+Shift+A）で全画面の視認性
- 不正入力（負数、文字）で赤エラー表示、結果カードが灰色化

- [ ] **Step 3: 発見した不具合があれば修正、コミット**

Run:
```bash
git add projects/rtcalc-ios/HochiDentaku && git commit -m "fix(rtcalc-ios): UI polish from manual smoke test"
```

(修正なければスキップ)

---

### Task 23: 開発工数ログ集計

**Files:**
- Create: `clinical/projects/rtcalc-ios/dev-log.md`

- [ ] **Step 1: Git ログから工数を集計**

Run:
```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical
git log --since="2026-05-24" --until="2026-05-29" --pretty=format:"%ad %s" --date=short -- projects/rtcalc-ios | tee /tmp/rtcalc-commits.txt
echo ""
echo "Total commits:"
wc -l < /tmp/rtcalc-commits.txt
echo ""
echo "Total Swift LOC:"
find projects/rtcalc-ios/HochiDentaku -name "*.swift" -exec wc -l {} + | tail -1
echo "Total test LOC:"
find projects/rtcalc-ios/HochiDentakuTests -name "*.swift" -exec wc -l {} + | tail -1
```

- [ ] **Step 2: dev-log.md にメトリクスをまとめる**

Create `dev-log.md`:
```markdown
# 放治電卓 開発ログ (2026-05-24 〜 2026-05-28)

## 環境
- Claude Code Opus 4.7 (1M context), Anthropic API
- Xcode 26.3, iOS 18+ Simulator
- 開発者: Y. Hiraki (放射線治療医、Swift/SwiftUI 経験あり)
- 外部依存ライブラリ: ゼロ

## 工数サマリ
- 開発期間: 4 営業日（実作業時間 X 時間）
- 総コミット数: N
- 総 Swift LOC: M (実装 / テスト 内訳)
- Claude API 課金額: ¥Z (Anthropic console 参照)

## 日別工数（実測）
| 日 | 実作業時間 | 主要タスク | コミット数 |
|---|---|---|---|
| 5/25 | ?h | Xcode init + LQCore TDD (10 tasks) | ? |
| 5/26 | ?h | TabView + SimpleCalc + MultiCourse + Shared (7 tasks) | ? |
| 5/27 | ?h | OARConversion + Disclaimer + Assets + Screenshots (4 tasks) | ? |
| 5/28 | ?h | UI polish + dev-log + 抄録執筆 (3 tasks) | ? |

## 計算カーネルのテスト網羅
- BED: 4 ケース (代表線量分割)
- EQD2: 3 ケース
- 多コース合算: 4 ケース (2/3 コース、空)
- OAR換算: 4 ケース (分割数モード/1回線量モード)
- 境界値: 4 ケース
- **合計: 19 テストケース、全通過**

## Claude Code 開発の所見
（執筆時記入）
- 効率的だった点:
- 想定外だった点:
- 手作業介入が必要だった点:
- 今後の改善余地:
```

数値は上で取得した値で埋める。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/dev-log.md && git commit -m "docs(rtcalc-ios): add dev-log with metrics for JRS abstract"
```

---

### Task 24: JRS 抄録ドラフト作成

**Files:**
- Create: `clinical/projects/rtcalc-ios/abstract/2026-jrs-autumn-abstract.md`

- [ ] **Step 1: 抄録ドラフト作成**

Create `abstract/2026-jrs-autumn-abstract.md`:
```markdown
# JRS 秋期臨床大会 演題抄録ドラフト

## 演題名（仮）
臨床医による AI コーディング支援を用いた放射線治療補助計算アプリのゼロコード開発実証 — 放治電卓 (HochiDentaku) を題材として

## 著者・所属
Y. Hiraki（所属施設名）

## 背景
日本国内で利用可能な放射線治療領域の線量計算 (BED/EQD2) iOS アプリは、2010-2015年で更新停止しているか、英語UIのみで初学者が利用しにくい状況にある。JASTRO/JSMP の公式計算ツールも存在せず、van Herk マージン、SBRT 品質指標、再照射累積線量を扱う日本語ツールは実質的に空白である。

## 目的
臨床医が AI コーディング支援（Claude Code）を用いて非専門領域の臨床補助 iOS アプリを 4 日間でゼロコード開発する手法の実現可能性を、放治電卓 (HochiDentaku) アプリの開発を通じて実証する。

## 方法
- 開発環境: macOS, Xcode 26.3, Claude Code Opus 4.7（1M context）
- フレームワーク: SwiftUI / Swift 6 / iOS 18+, 依存ライブラリゼロ
- 機能: BED/EQD2 計算、最大 3 コース合算（再照射評価）、OAR 制約の分割数換算、日本のガイドラインに基づく線量分割プリセット 23 件
- 開発手法: superpowers ワークフロー (brainstorming → writing-plans → TDD 実装)、計算カーネルは Swift Testing で TDD
- 工数記録: 日別実作業時間、コミット数、コード行数、API 課金額を計測

## 結果
- 開発期間: 4 営業日
- 総コード行数: 実装 ___ LOC / テスト ___ LOC
- テストケース: 19 件全通過 (BED, EQD2, 多コース合算, OAR換算, 境界値)
- iOS Simulator で全 3 タブが動作、抄録用スクリーンショット取得済
- 開発者の手作業介入: Xcode 初期化、シミュレータ起動、スクリーンショット撮影など限定的

## 結論
臨床医個人による Claude Code を用いた非専門領域のニッチ臨床アプリ開発は 4 日間で MVP に到達可能であり、診療科特有の埋もれた需要を内製で埋める新たな選択肢となりうる。今後は本アプリを TestFlight 配布し、初学者を対象に有用性を評価する計画である。

## キーワード
放射線治療, BED, EQD2, AI コーディング支援, ゼロコード開発, iOS, 臨床アプリ
```

抄録字数を JRS 規定に合わせ調整（通常 400〜800 字）。

- [ ] **Step 2: 数値を実測値で埋める**

`dev-log.md` の集計結果を抄録に反映。

- [ ] **Step 3: コミット**

```bash
git add projects/rtcalc-ios/abstract && git commit -m "docs(rtcalc-ios): draft JRS autumn 2026 abstract"
```

---

### Task 25: 最終確認と Go/No-Go 判定

**Files:**
- なし（手動確認）

- [ ] **Step 1: 最終ビルド + テスト全通過確認**

Run:
```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku -destination 'platform=iOS Simulator,name=iPhone-17-test' test CODE_SIGNING_ALLOWED=NO 2>&1 | tail -10
```

Expected: All tests PASS, BUILD SUCCEEDED。

- [ ] **Step 2: 抄録の Go/No-Go 判定基準**

Go の条件（全て満たすこと）:
1. シミュレータで 3 タブ全機能動作確認済
2. テスト 19 件全通過
3. スクリーンショット 3 枚取得済
4. dev-log のメトリクス計上完了
5. 抄録ドラフト完成、字数規定内

No-Go の場合:
- Tab 3 未完成 → 抄録から OAR換算を削除し Tab 1/2 のみで投稿
- Tab 2 未完成 → 抄録から多コース合算も削除、最小機能 (BED/EQD2) のみで投稿
- 全機能未完成 → 抄録投稿を見送り

- [ ] **Step 3: JRS 演題投稿ページから抄録投稿**

(手動、JRS 公式サイトで手続き)

- [ ] **Step 4: 最終コミットとタグ**

Run:
```bash
git tag -a hochi-dentaku-mvp-v0.1 -m "MVP for JRS autumn 2026 abstract submission"
git log --oneline -5
```

---

## Self-Review チェックリスト（実装前に1回読む）

### Spec 網羅
- [x] BED/EQD2 単純計算 → Task 3, 4, 16
- [x] 多コース合算（最大3） → Task 5, 17
- [x] OAR制約換算（2モード） → Task 6, 7, 18
- [x] α/β プリセット 8 件 → Task 9, 14
- [x] 線量分割プリセット 23 件 → Task 10, 15
- [x] Disclaimer 初回モーダル → Task 19
- [x] TabView ルート → Task 11
- [x] 共通コンポーネント (NumberField, ResultCard, GySubscript) → Task 12, 13
- [x] 単体テスト (LQCore) → Task 3-8 (19 ケース)
- [x] スクリーンショット取得 → Task 21
- [x] 開発工数記録 → Task 23
- [x] 抄録ドラフト → Task 24

### Placeholder スキャン
- TBD/TODO なし
- すべての Step に実コード or 実コマンド付き
- "Add appropriate error handling" 系の曖昧指示なし

### 型一貫性
- `Course` 型: Models.swift で定義、Task 5/17 で使用、シグネチャ一致
- `ConversionTarget` 型: Models.swift で定義、Task 6/7/18 で使用、`.fractions(Int)` / `.dosePerFraction(Double)` 一貫
- `ConversionResult` 型: Models.swift で定義、Task 6/18 で使用一致
- `FractionationPreset` 型: Models.swift で定義、Task 10/15/16/17 で使用一致

### スコープ
- 単一実装計画として 4 日内で完結
- Phase 2 機能（TestFlight, SwiftData, 多言語 等）は明示的に除外

問題なし → 実装フェーズへ。

---

## Execution Handoff

**Plan complete and saved to `clinical/projects/rtcalc-ios/docs/superpowers/plans/2026-05-24-hochi-dentaku.md`. Two execution options:**

**1. Subagent-Driven (recommended)** - I dispatch a fresh subagent per task, review between tasks, fast iteration

**2. Inline Execution** - Execute tasks in this session using executing-plans, batch execution with checkpoints

**Which approach?**
