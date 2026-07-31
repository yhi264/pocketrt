# PocketRT G1（実機投入）実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 放治電卓を PocketRT にリネームし、TestFlight 内部テストで開発者本人の iPhone にインストールできる状態にする（spec の G1 到達）。

**Architecture:** 既存の 4 タブ構成・計算カーネル・テスト 32 件はそのまま維持する。変更はプロジェクト識別子とビルド設定、および配布に必要な資材（アイコン・プライバシーポリシー・審査申告）に限定する。唯一のコード変更は `ScheduleViewModel` への時刻注入で、これは既知の未テスト箇所 `upcomingEntries` を検証可能にするために必要な最小の変更である。

**Tech Stack:** Swift 6.0 / SwiftUI / iOS 18.0+ / Swift Testing / xcodegen 2.45.4 / Xcode 26.3

## Global Constraints

- Swift バージョンは `6.0` を維持する
- iOS デプロイメントターゲットは `18.0` を維持する
- **外部依存ライブラリを追加しない**（Swift 標準 + SwiftUI のみ）
- **`.pbxproj` を直接編集しない。** `project.yml` を編集して `xcodegen generate` を実行する
- 各タスクの完了条件は**テスト 32 件（Task 2 以降は 37 件）が全通過すること**
- コミットメッセージ規約: `feat(rtcalc-ios):` / `fix(rtcalc-ios):` / `test(rtcalc-ios):` / `refactor(rtcalc-ios):` / `chore(rtcalc-ios):` / `docs(rtcalc-ios):`
- コミットには毎回 `Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>` を付ける
- 作業ディレクトリは `/Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios`
- テスト実行コマンドは常に `CODE_SIGNING_ALLOWED=NO` を付ける（シミュレータ実行で署名を不要にするため）

## テスト実行コマンド（全タスク共通）

Task 1 完了後は以下を使う。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj \
           -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build \
           CODE_SIGNING_ALLOWED=NO \
           test 2>&1 | tail -15
```

Task 1 完了前は `PocketRT` を `HochiDentaku` に読み替える。

---

## 実行順序の変更（2026-07-31 決定）

計画作成後に 2 点の運用を変更した。

### 1. ASC でのアプリ名登録を前倒しする

当初は Task 6 Step 1 に置いていたが、**Task 2 と並行して先に実施する**。

理由は、ASC のアプリ名が App Store 全体で一意である必要があり、`PocketRT` が取得できるかどうかが計画全体の前提を左右するため。取得できなかった場合、既に完了した Task 1 のリネームをやり直すか、コード名と App Store 表示名の不一致を受け入れるかの判断が必要になる。この判断は早いほど手戻りが小さい。

一意性の要求が実際にあるのは ASC のアプリ名のみである。Bundle ID は逆ドメインで名前空間化されており、Xcode のターゲット名とディレクトリ名にはそもそも一意性の要求がない。

前倒しの結果、Task 5（プライバシーポリシー公開）で作る GitHub リポジトリ名も、確定したアプリ名に合わせられる。

### 2. マージ直前に Codex レビューを 1 回行う

`feature/pocketrt-g1` を `main` にマージする前、Task 6 の実機 smoke を通した後の完成 diff に対して Codex レビューを 1 回実施する。

運用は `homelab/stacknest/CLAUDE.md` の「Codex レビューの実行ポリシー」に準拠する。

- **起動前に必ず人間に実行可否を確認する**（ChatGPT Plus の利用枠を消費する別モデル呼び出しのため、無確認で自動実行しない）
- 実機 smoke を通した後の完成 diff に対して 1 回。TDD の赤→緑の反復中やマージ後には回さない
- レビューゲート（stop 前の自動レビュー）は有効化しない

タスクごとのコミット前には実施しない。本計画の 6 タスクで毎回実施すると利用枠の消費が 6 倍になる一方、リネーム・ビルド設定・アイコン生成が中心の本計画では、完成 diff を 1 回見れば同等の指摘が得られる。

---

## ファイル構成

| ファイル | 責務 | Task |
|---|---|---|
| `app/project.yml` | xcodegen 設定。ターゲット名・Bundle ID・署名・Info.plist プロパティ | 1, 3 |
| `app/PocketRT/` （`app/HochiDentaku/` から改名） | アプリ本体のソース | 1 |
| `app/PocketRTTests/` （`app/HochiDentakuTests/` から改名） | テスト | 1 |
| `app/PocketRT/Info.plist` | 表示名・暗号化申告 | 1, 3 |
| `app/PocketRT/Features/Schedule/ScheduleViewModel.swift` | 時刻注入の追加 | 2 |
| `app/PocketRTTests/ScheduleViewModelTests.swift` | 新規。`upcomingEntries` の回帰テスト | 2 |
| `app/tools/make-icon.swift` | 新規。アイコン生成スクリプト（図案をコードとして保持） | 4 |
| `app/PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/` | 生成された 1024×1024 PNG | 4 |
| 別リポジトリ `pocketrt-site` | プライバシーポリシーの公開 | 5 |

---

## Task 1: プロジェクト全体を PocketRT にリネーム

App Store Connect にアプリを登録すると Bundle ID は変更できなくなる。登録前の現時点が唯一のリネーム機会である。

**Files:**
- Modify: `app/project.yml`
- Modify: `app/HochiDentaku/Info.plist` → `app/PocketRT/Info.plist`
- Modify: `app/HochiDentakuTests/LQCoreTests.swift`（`@testable import` 行）
- Modify: `app/HochiDentakuTests/ScheduleCalculatorTests.swift`（`@testable import` 行）
- Rename: `app/HochiDentaku/` → `app/PocketRT/`
- Rename: `app/HochiDentakuTests/` → `app/PocketRTTests/`
- Delete: `app/HochiDentaku.xcodeproj/`（`xcodegen` が `PocketRT.xcodeproj` を新規生成するため）

**Interfaces:**
- Consumes: なし（最初のタスク）
- Produces: 以降の全タスクが `app/PocketRT/` および `PocketRT.xcodeproj` / スキーム名 `PocketRT` を前提とする。Bundle ID は `jp.yoshiki.PocketRT`

- [ ] **Step 1: リネーム前のベースラインを確認する**

現状のテストが通ることを先に確認する。壊れた状態からリネームを始めると原因の切り分けができなくなる。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project HochiDentaku.xcodeproj -scheme HochiDentaku \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO test 2>&1 | tail -5
```

Expected: `Test run with 32 tests in 8 suites passed` と `** TEST SUCCEEDED **`

- [ ] **Step 2: ディレクトリを git mv でリネームする**

`git mv` を使うことで、git がリネームとして追跡し履歴が繋がる。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
git mv HochiDentaku PocketRT
git mv HochiDentakuTests PocketRTTests
git rm -r --quiet HochiDentaku.xcodeproj
```

- [ ] **Step 3: project.yml を書き換える**

`app/project.yml` の全体を以下で置き換える。`DEVELOPMENT_TEAM` は Task 3 で設定するため、この時点では空のままにする。`CODE_SIGNING_REQUIRED` と `CODE_SIGNING_ALLOWED` の行は削除する（Task 3 で Archive するために既定値へ戻す必要があり、テスト時はコマンドライン引数で無効化するため）。

```yaml
name: PocketRT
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
targets:
  PocketRT:
    type: application
    platform: iOS
    sources:
      - PocketRT
    info:
      path: PocketRT/Info.plist
      properties:
        UILaunchScreen: {}
        CFBundleDisplayName: PocketRT
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: jp.yoshiki.PocketRT
        GENERATE_INFOPLIST_FILE: NO
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
  PocketRTTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - PocketRTTests
    dependencies:
      - target: PocketRT
```

- [ ] **Step 4: Info.plist の表示名を書き換える**

`app/PocketRT/Info.plist` の `CFBundleDisplayName` の値を変更する。

変更前:
```xml
	<key>CFBundleDisplayName</key>
	<string>放治電卓</string>
```

変更後:
```xml
	<key>CFBundleDisplayName</key>
	<string>PocketRT</string>
```

- [ ] **Step 5: テストの import 文を書き換える**

`app/PocketRTTests/LQCoreTests.swift` と `app/PocketRTTests/ScheduleCalculatorTests.swift` の両方で、`@testable import HochiDentaku` を `@testable import PocketRT` に変更する。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
grep -rn "@testable import HochiDentaku" PocketRTTests/
```

上記で出た全ファイルを編集する。編集後に再度 grep して 0 件になることを確認する。

- [ ] **Step 6: Xcode プロジェクトを再生成する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodegen generate
ls -d PocketRT.xcodeproj
```

Expected: `PocketRT.xcodeproj` が存在すること。`HochiDentaku.xcodeproj` が残っていた場合は削除する。

- [ ] **Step 7: テストを実行して 32 件が通ることを確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
rm -rf build
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO test 2>&1 | tail -15
```

Expected: `Test run with 32 tests in 8 suites passed` と `** TEST SUCCEEDED **`

`build/` を消してから実行するのは、旧ターゲット名のキャッシュが残っていると誤った成功を報告することがあるため。

- [ ] **Step 8: dev-log に改名の経緯を追記する**

`app/dev-log.md` のマイルストーン表に行を追加する。既存の「放治電卓」表記は開発史の記録として書き換えない。

```markdown
| 2026-07-31 | アプリ名を PocketRT に確定・全リネーム（JRS ポスター採択を受けた配布準備） |
```

さらに同ファイルの末尾に節を追加する。

```markdown
## 改名の経緯（2026-07-31）

開発時の仮称「放治電卓」から `PocketRT` へ変更した。理由は 2 点。

1. 「電卓」が単機能を示唆し、スケジュール機能や今後の拡張と整合しない
2. 「放治」は放射線治療科の外（技師・看護師・他科）に通じない内輪の略語であり、他施設への配布と英文誌投稿に適さない

命名候補の重複確認により RTKit（Apple の組み込み RTOS と同名）、Radikit（Cisco RADKit および Berkeley Lab の放射線データ解析ソフト Radkit と衝突）、DoseKit（App Store に同名アプリが実在）を却下した。詳細は `docs/superpowers/specs/2026-07-31-pocketrt-phase2-design.md` §4.1 を参照。
```

- [ ] **Step 9: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
refactor(rtcalc-ios): アプリ名を PocketRT にリネーム

App Store Connect 登録前に Bundle ID を確定させるため、
プロジェクト全体を HochiDentaku から PocketRT に改名した。

- Bundle ID: jp.yoshiki.HochiDentaku -> jp.yoshiki.PocketRT
- ターゲット / ディレクトリ / スキーム名を PocketRT に統一
- テスト 32 件は全通過を維持

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 2: upcomingEntries を検証可能にして回帰テストを追加

`dev-log.md:103` に記録された既知の欠落を塞ぐ。`ScheduleViewModel.upcomingEntries` は過去に off-by-one バグを起こしたが、`Date()` を直接呼んでいるため実行日に依存し、テストが書けない状態にある。時刻を注入可能にしてからテストを追加する。

**Files:**
- Modify: `app/PocketRT/Features/Schedule/ScheduleViewModel.swift`
- Create: `app/PocketRTTests/ScheduleViewModelTests.swift`

**Interfaces:**
- Consumes: Task 1 の `PocketRT` ターゲット名、`ScheduleCalculator.generate(fractions:startDate:rules:holidays:calendar:)`、`ScheduleResult.fractionsCompleted(by:calendar:)`、`DateKey(year:month:day:)` と `DateKey.date(in:)`
- Produces:
  - `ScheduleViewModel.init(clock: @escaping () -> Date = { Date() })` — 時刻の注入口。既存の呼び出し `ScheduleViewModel()` はデフォルト引数によりそのまま動作する
  - `ScheduleViewModel.upcomingEntries(maxCount: Int = 14) -> [ScheduleEntry]` — シグネチャは変更しない。内部で `clock()` を参照する
  - `ScheduleEntry(date:isTreatment:fractionNumber:restReason:)` — 既存の型。変更なし

### テストの前提となる日付（2026 年 8 月）

計画中のテストはすべてこのスケジュールを使う。開始日 2026-08-03（月）、10 Fr、平日のみ照射、祝日は休止。

| 日付 | 曜日 | 判定 | Fr 番号 |
|---|---|---|---|
| 8/3 | 月 | 照射 | 1 |
| 8/4 | 火 | 照射 | 2 |
| 8/5 | 水 | 照射 | 3 |
| 8/6 | 木 | 照射 | 4 |
| 8/7 | 金 | 照射 | 5 |
| 8/8 | 土 | 休止（土曜） | — |
| 8/9 | 日 | 休止（日曜） | — |
| 8/10 | 月 | 照射 | 6 |
| 8/11 | 火 | 休止（**山の日**） | — |
| 8/12 | 水 | 照射 | 7 |
| 8/13 | 木 | 照射 | 8 |
| 8/14 | 金 | 照射 | 9 |
| 8/15 | 土 | 休止（土曜） | — |
| 8/16 | 日 | 休止（日曜） | — |
| 8/17 | 月 | 照射 | 10 |

2026-08-11 が山の日であることは `HolidayProvider.swift:79` で確認済み。

- [ ] **Step 1: 失敗するテストを書く**

`app/PocketRTTests/ScheduleViewModelTests.swift` を新規作成する。

```swift
import Testing
import Foundation
@testable import PocketRT

@Suite("ScheduleViewModel.upcomingEntries")
struct ScheduleViewModelUpcomingEntriesTests {

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        DateKey(year: y, month: m, day: d).date(in: .jstGregorian)
    }

    /// 開始日 2026-08-03（月）、10 Fr、平日のみ照射の ViewModel を作る。
    /// today で「今日」を固定する。
    private func makeVM(today: Date) -> ScheduleViewModel {
        let vm = ScheduleViewModel(clock: { today })
        vm.totalDoseText = "30"
        vm.fractionsText = "10"
        vm.startDate = date(2026, 8, 3)
        vm.includeWeekends = false
        vm.includeHolidays = false
        return vm
    }

    @Test("初日が今日なら先頭エントリは Fr 1")
    func firstDayIsFractionOne() {
        let vm = makeVM(today: date(2026, 8, 3))
        let entries = vm.upcomingEntries()
        #expect(entries.first?.isTreatment == true)
        #expect(entries.first?.fractionNumber == 1)
        #expect(DateKey(from: entries.first!.date) == DateKey(year: 2026, month: 8, day: 3))
    }

    @Test("3 回目の照射日が今日なら先頭エントリは Fr 3（off-by-one 回帰）")
    func thirdDayIsFractionThree() {
        let vm = makeVM(today: date(2026, 8, 5))
        let entries = vm.upcomingEntries()
        #expect(entries.first?.fractionNumber == 3)
    }

    @Test("土日は休止として理由が付く")
    func weekendsAreRest() {
        let vm = makeVM(today: date(2026, 8, 3))
        let entries = vm.upcomingEntries()
        // index 5 = 8/8(土), index 6 = 8/9(日)
        #expect(entries[5].isTreatment == false)
        #expect(entries[5].restReason == "土曜")
        #expect(entries[5].fractionNumber == nil)
        #expect(entries[6].isTreatment == false)
        #expect(entries[6].restReason == "日曜")
    }

    @Test("祝日は休止として祝日名が付く")
    func holidayIsRestWithName() {
        let vm = makeVM(today: date(2026, 8, 3))
        let entries = vm.upcomingEntries()
        // index 8 = 8/11(火) 山の日
        #expect(DateKey(from: entries[8].date) == DateKey(year: 2026, month: 8, day: 11))
        #expect(entries[8].isTreatment == false)
        #expect(entries[8].restReason == "山の日")
    }

    @Test("開始日が未来なら先頭エントリは開始日で Fr 1")
    func futureStartBeginsAtStartDate() {
        let today = date(2026, 8, 3)
        let vm = ScheduleViewModel(clock: { today })
        vm.totalDoseText = "30"
        vm.fractionsText = "10"
        vm.startDate = date(2026, 8, 10)
        vm.includeWeekends = false
        vm.includeHolidays = false
        let entries = vm.upcomingEntries()
        #expect(DateKey(from: entries.first!.date) == DateKey(year: 2026, month: 8, day: 10))
        #expect(entries.first?.fractionNumber == 1)
    }
}
```

- [ ] **Step 2: テストを実行して失敗することを確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO test 2>&1 | tail -20
```

Expected: コンパイルエラー。`ScheduleViewModel` に `init(clock:)` が存在しないため `extra argument 'clock' in call` 等が出る。

この失敗が出ることが重要である。出ずに成功した場合、テストが実際には対象を検証していない。

- [ ] **Step 3: ScheduleViewModel に時刻注入を実装する**

`app/PocketRT/Features/Schedule/ScheduleViewModel.swift` を 3 箇所変更する。

変更 1: クラス宣言直後に `clock` プロパティと `init` を追加する。

変更前（1〜13 行目付近）:
```swift
@Observable
final class ScheduleViewModel {
    var totalDoseText: String = "60"
```

変更後:
```swift
@Observable
final class ScheduleViewModel {
    /// 「今日」を返すクロージャ。テストで固定日を注入するために外から差し替えられる。
    private let clock: () -> Date

    init(clock: @escaping () -> Date = { Date() }) {
        self.clock = clock
    }

    var totalDoseText: String = "60"
```

変更 2: `todayCompletedFractions` の `Date()` を `clock()` に置き換える。

変更前:
```swift
    var todayCompletedFractions: Int {
        schedule?.fractionsCompleted(by: Date()) ?? 0
    }
```

変更後:
```swift
    var todayCompletedFractions: Int {
        schedule?.fractionsCompleted(by: clock()) ?? 0
    }
```

変更 3: `upcomingEntries` の `Date()` を `clock()` に置き換える。

変更前:
```swift
        let today = cal.startOfDay(for: Date())
```

変更後:
```swift
        let today = cal.startOfDay(for: clock())
```

- [ ] **Step 4: テストを実行して 37 件すべてが通ることを確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO test 2>&1 | tail -20
```

Expected: `Test run with 37 tests in 9 suites passed` と `** TEST SUCCEEDED **`

既存 32 件 + 新規 5 件 = 37 件。スイートは 8 + 1 = 9。

もし新規テストが落ちた場合、`upcomingEntries` の実装に実際のバグがある可能性がある。その場合は期待値ではなく実装を疑い、上記のスケジュール表と照合して原因を特定する。

- [ ] **Step 5: dev-log の既知の欠落を解消済みに更新する**

`app/dev-log.md` の末尾「今後の改善余地」から次の行を削除する。

```markdown
- upcomingEntries の単体テスト追加（現在は目視検証のみ）
```

同じく「想定外だった点」の該当行の末尾を更新する。

変更前:
```markdown
- **upcomingEntries の off-by-one**: 累積カウンタ式で実装したため今日の Fr 番号が +1 ずれた。日付ごとに `fractionsCompleted` を直接呼ぶ形にリファクタして解消（シミュレータ目視で発見、テスト未追加）
```

変更後:
```markdown
- **upcomingEntries の off-by-one**: 累積カウンタ式で実装したため今日の Fr 番号が +1 ずれた。日付ごとに `fractionsCompleted` を直接呼ぶ形にリファクタして解消（シミュレータ目視で発見）。2026-07-31 に時刻注入を導入して単体テスト 5 件を追加し、回帰を検出できる状態にした
```

- [ ] **Step 6: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
test(rtcalc-ios): upcomingEntries の回帰テスト 5 件を追加

ScheduleViewModel が Date() を直接参照していたため実行日に依存し、
テストが書けない状態だった。clock クロージャの注入により固定日で
検証できるようにし、既知の off-by-one を含む 5 ケースを追加した。

- ScheduleViewModel.init(clock:) を追加（デフォルト引数で既存呼び出しは無変更）
- 32 件 -> 37 件

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 3: 配布用ビルド設定（署名・暗号化申告・バージョン）

Archive を作成して TestFlight にアップロードするために必要な設定を入れる。

**Files:**
- Modify: `app/project.yml`
- Modify: `app/PocketRT/Info.plist`

**Interfaces:**
- Consumes: Task 1 の `project.yml` 構造
- Produces: Archive 可能なビルド設定。Task 6 が使用する

- [ ] **Step 1: Xcode に Apple ID を追加して Team ID を取得する（手作業）**

この手順は GUI 操作のため人間が実行する。

1. Xcode を起動する
2. メニューバーから `Xcode` > `Settings...` > `Accounts` タブを開く
3. 左下の `+` から `Apple ID` を選び、Apple Developer Program に登録した Apple ID でサインインする
4. サインイン後、アカウント右側に表示されるチーム名を選択する
5. `Team ID`（英数字 10 文字）を控える

Team ID は developer.apple.com にログインし `Account` > `Membership details` からも確認できる。

Team ID は秘匿情報ではない（配布されたアプリのバイナリから読み取れる公開識別子）ため、`project.yml` に直接記載してよい。

確認コマンド:
```bash
security find-identity -v -p codesigning
```

Expected: `Apple Development: <名前> (XXXXXXXXXX)` の形式で 1 件以上表示される。0 件の場合は Xcode でのサインインが完了していない。

- [ ] **Step 2: project.yml に Team ID とバージョンを設定する**

`app/project.yml` の `settings.base` を編集する。`XXXXXXXXXX` を Step 1 で取得した実際の Team ID に置き換える。

変更前:
```yaml
settings:
  base:
    SWIFT_VERSION: "6.0"
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
    DEVELOPMENT_TEAM: ""
    CODE_SIGN_STYLE: Automatic
```

変更後:
```yaml
settings:
  base:
    SWIFT_VERSION: "6.0"
    MARKETING_VERSION: "0.9.0"
    CURRENT_PROJECT_VERSION: "1"
    DEVELOPMENT_TEAM: "XXXXXXXXXX"
    CODE_SIGN_STYLE: Automatic
```

`MARKETING_VERSION` を 0.9.0 にするのは、G1 時点を「配布可能だが機能追加前」と位置づけるため。G3（コード凍結）で 1.0.0 に上げる。

- [ ] **Step 3: 暗号化の非該当を申告する**

`app/project.yml` の `targets.PocketRT.info.properties` に 1 行追加する。この申告がないと、ビルドを提出するたびに App Store Connect で輸出コンプライアンスの質問に答える必要が生じる。本アプリは HTTPS 通信すら行わないため非該当である。

変更前:
```yaml
      properties:
        UILaunchScreen: {}
        CFBundleDisplayName: PocketRT
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
```

変更後:
```yaml
      properties:
        UILaunchScreen: {}
        CFBundleDisplayName: PocketRT
        ITSAppUsesNonExemptEncryption: false
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
```

- [ ] **Step 4: プロジェクトを再生成してテストが通ることを確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodegen generate
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO test 2>&1 | tail -10
```

Expected: `Test run with 37 tests in 9 suites passed`

- [ ] **Step 5: ~~実機向けビルドが署名込みで通ることを確認する~~ → 実施しない（2026-07-31 決定）**

> **本ステップは削除する。** 当初は署名の動作確認として `generic/platform=iOS` での**開発（Development）ビルド**を置いていたが、これは G1 に不要な経路を検証していた。
>
> 開発用プロビジョニングプロファイルは**登録済みデバイスが最低 1 台必要**で、デバイス 0 台のチームでは生成できない（実際に `Your team has no devices from which to generate a provisioning profile` で失敗した）。一方 **TestFlight 配布に必要なのは App Store 配布用プロファイルであり、デバイス登録を必要としない。**
>
> デバイスを登録すれば Xcode から実機へ直接インストールでき反復が速くなるが、開発機（Hackintosh）と iPhone が同一 LAN 上に揃う機会がほとんどない運用実態のため、この利点は得られない（Xcode の無線インストールは Bonjour/mDNS に依存し、Tailscale 経由では機能しない）。
>
> **署名の検証は Task 6 Step 2 の Archive で行う。** そこが本来必要な経路であり、失敗すればその時点で判明する。

以下は削除された旧手順（記録として残す）。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'generic/platform=iOS' \
           -derivedDataPath build \
           build 2>&1 | tail -10
```

Expected: `** BUILD SUCCEEDED **`

失敗する場合の典型的な原因:
- `DEVELOPMENT_TEAM` が誤っている、または空
- Xcode のサインインが完了していない
- Bundle ID `jp.yoshiki.PocketRT` が他の開発者に既に使われている（この場合は別の Bundle ID を選ぶ必要がある）

- [ ] **Step 6: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
chore(rtcalc-ios): TestFlight 配布用のビルド設定を追加

- DEVELOPMENT_TEAM を設定し実機向け署名を有効化
- ITSAppUsesNonExemptEncryption=false を申告（HTTPS 通信も行わないため非該当）
- MARKETING_VERSION を 0.9.0 に

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 4: アプリアイコンの作成

`AppIcon.appiconset` に画像が 1 枚もないため、このままでは Archive できない。図案をコードとして残し、後から修正・再生成できる形にする。

**Files:**
- Create: `app/tools/make-icon.swift`
- Create: `app/PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`
- Modify: `app/PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`

**Interfaces:**
- Consumes: Task 1 のディレクトリ構成
- Produces: `AppIcon` アセット。Task 6 の Archive が必要とする

図案の方針は spec §4.5 に従う。小サイズ（ホーム画面 60pt）で判別できること、細線と小さな文字を使わないこと。ここでは「同心円の的にビームが当たる」構図とする。放射線治療の標的照射を表し、線が太いため縮小に耐える。

- [ ] **Step 1: アイコン生成スクリプトを作る**

`app/tools/make-icon.swift` を新規作成する。AppKit のみを使い、外部ツールに依存しない。

```swift
#!/usr/bin/env swift
import AppKit
import Foundation

// PocketRT アプリアイコン生成スクリプト
// 使い方: swift tools/make-icon.swift <出力先パス>
// 図案: 濃紺のグラデーション背景 + 同心円の標的 + 上から降るビーム帯

let size = 1024
let outputPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "AppIcon-1024.png"

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0
) else {
    fatalError("ビットマップの作成に失敗しました")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

let w = CGFloat(size)
let center = CGPoint(x: w / 2, y: w / 2)

// 背景グラデーション（濃紺 -> 青）
let colorSpace = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    CGColor(red: 0.09, green: 0.20, blue: 0.33, alpha: 1.0),
    CGColor(red: 0.15, green: 0.39, blue: 0.62, alpha: 1.0)
] as CFArray
if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: 0, y: w),
        end: CGPoint(x: w, y: 0),
        options: []
    )
}

// ビーム帯（上端から中心へ）
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.28))
ctx.fill(CGRect(x: center.x - 70, y: center.y, width: 140, height: w / 2))

// 標的の外円（白い太線）
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1.0))
ctx.setLineWidth(56)
ctx.addArc(center: center, radius: 290, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.strokePath()

// 標的の中円
ctx.setLineWidth(44)
ctx.addArc(center: center, radius: 180, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.strokePath()

// 標的の中心（塗り）
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1.0))
ctx.addArc(center: center, radius: 84, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.fillPath()

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("PNG への変換に失敗しました")
}
try png.write(to: URL(fileURLWithPath: outputPath))
print("生成しました: \(outputPath) (\(size)x\(size))")
```

- [ ] **Step 2: スクリプトを実行してアイコンを生成する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
swift tools/make-icon.swift PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
```

Expected: `生成しました: ... (1024x1024)` と表示される。

- [ ] **Step 3: 生成された画像を目視で確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
sips -g pixelWidth -g pixelHeight PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
open PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
```

Expected: `pixelWidth: 1024` / `pixelHeight: 1024`。プレビューで同心円とビーム帯が見えること。

**判断が必要な点**: プレビューを縮小表示して、ホーム画面サイズで何が描かれているか判別できるか確認する。判別できない場合は Step 1 のスクリプトで線幅（`setLineWidth`）と半径を調整して再生成する。図案がコードにあるため何度でもやり直せる。

- [ ] **Step 4: Contents.json を更新する**

`app/PocketRT/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json` の全体を以下で置き換える。iOS 18 以降は 1024×1024 の単一画像で全サイズが賄われる。

```json
{
  "images" : [
    {
      "filename" : "AppIcon-1024.png",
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

- [ ] **Step 5: ビルドしてアイコンが組み込まれることを確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'platform=iOS Simulator,name=iPhone-17-test' \
           -derivedDataPath build CODE_SIGNING_ALLOWED=NO \
           build 2>&1 | tail -10
APP=$(find build -name "PocketRT.app" -type d | head -1)
ls "$APP" | grep -i appicon
```

Expected: `** BUILD SUCCEEDED **` と、`AppIcon60x60@2x.png` などのファイルが `.app` 内に存在すること。1 件も出ない場合は `Contents.json` の記述か `ASSETCATALOG_COMPILER_APPICON_NAME` の設定を確認する。

- [ ] **Step 6: シミュレータのホーム画面で見え方を確認する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcrun simctl boot "iPhone-17-test" 2>/dev/null || true
open -a Simulator
APP=$(find build -name "PocketRT.app" -type d | head -1)
xcrun simctl install booted "$APP"
```

シミュレータのホーム画面で PocketRT のアイコンを確認し、スクリーンショットを `app/screenshots/07-appicon-home.png` として保存する。

```bash
xcrun simctl io booted screenshot app/screenshots/07-appicon-home.png
```

- [ ] **Step 7: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
feat(rtcalc-ios): アプリアイコンを追加

同心円の標的にビームが当たる図案。AppKit のみで生成するスクリプトを
tools/make-icon.swift に置き、図案をコードとして保持することで
後から調整・再生成できるようにした。

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 5: プライバシーポリシーの公開

TestFlight 外部テスト（G2）の Test Information でポリシー URL が必須になる。内部テストの時点では不要だが、Web への公開には反映待ちが生じるため先に済ませる。

**Files:**
- Create: 別リポジトリ `pocketrt-site` の `index.html`
- Create: `app/docs/privacy-policy.md`（本文の原本をこのリポジトリにも残す）

**Interfaces:**
- Consumes: Task 1 で確定したアプリ名 PocketRT
- Produces: 公開 URL。Task 6 および G2 の App Store Connect 設定で使用する

- [ ] **Step 1: ポリシー本文をこのリポジトリに書く**

`app/docs/privacy-policy.md` を新規作成する。本アプリは一切のデータを収集しないため内容は短い。

```markdown
# PocketRT プライバシーポリシー

最終更新日: 2026-07-31

## 収集する情報

PocketRT は、利用者の個人情報を一切収集しません。

本アプリに入力された線量・分割回数・治療開始日などの情報は、すべて利用者の端末内でのみ処理され、開発者を含む第三者に送信されることはありません。本アプリはネットワーク通信を行いません。

## 第三者への提供

収集する情報がないため、第三者への提供は行いません。解析ツール・広告 SDK・クラッシュレポート収集ツールのいずれも組み込んでいません。

## 本アプリの位置づけ

PocketRT は放射線治療に従事する医療専門職向けの教育・参考用ツールです。診断または治療の判断を行うものではありません。臨床上の判断は、各施設のプロトコルおよび担当医の責任において行われる必要があります。

## お問い合わせ

本ポリシーに関するお問い合わせは、App Store Connect に登録された開発者連絡先までお願いします。
```

- [ ] **Step 2: GitHub アカウントを確認する（グローバル規約）**

書き込み操作の前に、対象リポジトリの owner と `gh` の active アカウントが一致していることを確認する。アカウントは `yhi264` / `shelfsmith` の 2 つがある。

```bash
env | grep -E "GITHUB_TOKEN|GH_TOKEN" || echo "トークン環境変数なし（OK）"
gh api user --jq .login
```

`GITHUB_TOKEN` または `GH_TOKEN` が設定されていると `gh auth switch` が無効化される。その場合は当該シェルで `unset GITHUB_TOKEN GH_TOKEN` を実行してから切り替える。

意図した owner と異なる場合:
```bash
gh auth switch --user <対象アカウント>
```

**このステップは人間の確認を要する。** どちらのアカウントで公開するかを決めてから次に進む。

- [ ] **Step 3: 公開用リポジトリを作成する**

```bash
cd /private/tmp/claude-502/-Users-yoshiki-SynologyDrive-Claude-code-clinical-projects-rtcalc-ios/797515ff-c8f3-4174-8a62-dae8566fab9f/scratchpad
mkdir -p pocketrt-site && cd pocketrt-site
git init -q
```

`index.html` を作成する。Step 1 の Markdown を HTML にしたもの。

```html
<!DOCTYPE html>
<html lang="ja">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PocketRT プライバシーポリシー</title>
<style>
  body { font-family: -apple-system, "Hiragino Sans", sans-serif; line-height: 1.8;
         max-width: 44rem; margin: 0 auto; padding: 2rem 1.2rem; color: #222; }
  h1 { font-size: 1.6rem; } h2 { font-size: 1.15rem; margin-top: 2rem; }
  @media (prefers-color-scheme: dark) { body { background: #111; color: #ddd; } }
</style>
</head>
<body>
<h1>PocketRT プライバシーポリシー</h1>
<p>最終更新日: 2026-07-31</p>

<h2>収集する情報</h2>
<p>PocketRT は、利用者の個人情報を一切収集しません。</p>
<p>本アプリに入力された線量・分割回数・治療開始日などの情報は、すべて利用者の端末内でのみ処理され、開発者を含む第三者に送信されることはありません。本アプリはネットワーク通信を行いません。</p>

<h2>第三者への提供</h2>
<p>収集する情報がないため、第三者への提供は行いません。解析ツール・広告 SDK・クラッシュレポート収集ツールのいずれも組み込んでいません。</p>

<h2>本アプリの位置づけ</h2>
<p>PocketRT は放射線治療に従事する医療専門職向けの教育・参考用ツールです。診断または治療の判断を行うものではありません。臨床上の判断は、各施設のプロトコルおよび担当医の責任において行われる必要があります。</p>

<h2>お問い合わせ</h2>
<p>本ポリシーに関するお問い合わせは、App Store Connect に登録された開発者連絡先までお願いします。</p>
</body>
</html>
```

```bash
git add index.html
git commit -q -m "PocketRT プライバシーポリシーを公開"
gh repo create pocketrt-site --public --source=. --push
```

- [ ] **Step 4: GitHub Pages を有効化する**

```bash
gh api -X POST repos/{owner}/pocketrt-site/pages \
  -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -5
```

`{owner}` は Step 2 で確認したアカウント名に置き換える。既に有効な場合は 409 が返るが問題ない。

- [ ] **Step 5: 公開 URL を確認する**

反映まで数分かかる。

```bash
curl -sS -o /dev/null -w "%{http_code}\n" https://<owner>.github.io/pocketrt-site/
```

Expected: `200`。`404` の場合は数分待って再実行する。

確定した URL を `app/docs/privacy-policy.md` の先頭に追記する。

```markdown
> 公開 URL: https://<owner>.github.io/pocketrt-site/
```

- [ ] **Step 6: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
docs(rtcalc-ios): プライバシーポリシーを追加し GitHub Pages で公開

TestFlight 外部テストの Test Information で URL が必須になるため先行して用意した。
本アプリはデータを一切収集せずネットワーク通信も行わないため、その旨を明示している。

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 6: App Store Connect 登録と TestFlight 内部配布

G1 の達成タスク。ここまでのタスクが完了していれば、Archive とアップロードが通る状態になっている。

**Files:**
- Modify: `app/dev-log.md`（配布記録の追記）
- Modify: `STATUS.md`（現状の更新）

**Interfaces:**
- Consumes: Task 1〜5 のすべて（Bundle ID、署名、アイコン、ポリシー URL）
- Produces: 実機で動作する PocketRT。以降の実使用フィードバックが機能トラックの優先度を決める

- [ ] **Step 1: App Store Connect でアプリを登録する（手作業）**

> **実行順序の変更**: 本ステップは Task 2 と並行して前倒しで実施する（本計画「実行順序の変更」節を参照）。Task 6 に到達した時点で完了しているはずなので、その場合は Step 2 へ進む。

GUI 操作のため人間が実行する。

1. [App Store Connect](https://appstoreconnect.apple.com/) にサインインする
2. `Apps` > `+` > `新規 App` を選択する
3. 以下を入力する

| 項目 | 値 |
|---|---|
| プラットフォーム | iOS |
| 名前 | `PocketRT` |
| プライマリ言語 | 日本語 |
| バンドル ID | `jp.yoshiki.PocketRT` |
| SKU | `pocketrt-001`（任意の一意な文字列） |
| ユーザーアクセス | 制限なし |

**名前が既に使用されている場合**: spec §4.1 の第 2 候補 `RadOncKit` を使う。その場合は Task 1 と Task 3 に戻り、Bundle ID とターゲット名を `RadOncKit` で再実行する。この判断は人間が行う。

4. 続けて `App 情報` > `年齢制限` を設定する

年齢制限の質問票で **「医療/治療情報」に該当あり**と申告する。本アプリは治療線量の換算と治療スケジュールという医療情報を扱うため、該当させるのが正確な申告である。結果として 17+ 相当の区分になるが、専門職向けアプリであるため支障はない。

5. `App のプライバシー` で **「データを収集しない」** を選択する

本アプリはネットワーク通信を行わず、入力値は端末内でのみ処理されるため、収集項目はゼロである。Task 5 で公開したプライバシーポリシー URL をここで登録する。

- [ ] **Step 2: Archive を作成する**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios/app
xcodebuild -project PocketRT.xcodeproj -scheme PocketRT \
           -destination 'generic/platform=iOS' \
           -archivePath build/PocketRT.xcarchive \
           archive 2>&1 | tail -10
```

Expected: `** ARCHIVE SUCCEEDED **`

失敗する場合は Task 3 Step 5 の実機ビルドが通っているかを先に確認する。

- [ ] **Step 3: Xcode Organizer からアップロードする（手作業）**

コマンドラインでのアップロード（`xcrun altool --upload-app`）は非推奨であり、App Store Connect API キーの発行が必要になる。初回は GUI が確実で速い。

1. Xcode を起動する
2. メニューバーから `Window` > `Organizer` を開く
3. `Archives` タブで `PocketRT` の最新アーカイブを選ぶ

`build/PocketRT.xcarchive` が Organizer に出ない場合は、Finder から `.xcarchive` をダブルクリックすると登録される。

4. `Distribute App` > `TestFlight Internal Only`（または `App Store Connect` > `Upload`）を選ぶ
5. 署名は `Automatically manage signing` のまま進める
6. アップロード完了を待つ

アップロード後、App Store Connect でビルドの処理（Processing）に 5〜30 分かかる。

- [ ] **Step 4: 内部テスターを登録して配布する（手作業）**

1. App Store Connect の `PocketRT` > `TestFlight` タブを開く
2. 処理が完了したビルドが表示されることを確認する
3. 左メニューの `内部テスト` > `+` からグループを作成する（例: `開発者本人`）
4. 自分の Apple ID をテスターとして追加する
5. ビルドをグループに割り当てる

**内部テストは β App Review が不要**なため、割り当て後すぐに招待メールが届く。

- [ ] **Step 5: iPhone にインストールして起動を確認する（手作業）**

1. iPhone に TestFlight アプリをインストールする（未導入の場合）
2. 招待メールのリンクを開き、PocketRT をインストールする
3. アプリを起動する

**確認項目:**

- Disclaimer モーダルが表示され、「同意して開始」で進めること
- 4 タブ（計算 / 合算 / 換算 / 予定）がすべて開くこと
- 単純計算タブで 60 Gy / 30 Fr を入力し、BED = 72.0 が表示されること
- 予定タブで開始日を設定し、終了予定日が表示されること
- ホーム画面のアイコンが意図通りに見えること

いずれかが失敗した場合、その内容を記録してから次のタスクの計画に反映する。

- [ ] **Step 6: 記録を更新する**

`app/dev-log.md` のマイルストーン表に追記する。

```markdown
| 2026-08-XX | TestFlight 内部テストで実機配布開始（G1 達成） |
```

`STATUS.md` を現状に合わせて更新する。最終更新日を書き換え、「完了済み」に次を追加する。

```markdown
- ✅ JRS 秋期臨床大会 2026 演題採択（ポスター発表、2026-09-11）
- ✅ アプリ名を PocketRT に確定（重複確認済み）
- ✅ Apple Developer Program 登録（2026-07-31）
- ✅ TestFlight 内部テストで実機配布開始
```

「ブロッカー / 未解消事項」から次の 2 行を削除する。

```markdown
- 🔲 Apple Developer Program 未登録（TestFlight 配布のための前提）
- 🔲 アプリ正式名称未確定（抄録から「放治電卓」を除外済、論文・配布時に再決定）
```

- [ ] **Step 7: コミットする**

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git add -A
git commit -m "$(cat <<'EOF'
docs(rtcalc-ios): G1 達成（TestFlight 内部テストで実機配布開始）

STATUS.md を採択済み・登録済みの現状に更新し、
Apple Developer Program とアプリ名称のブロッカーを解消済みとした。

Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Task 7: マージ前の Codex レビュー

Task 6 の実機 smoke まで完了した後、`feature/pocketrt-g1` の完成 diff に対して Codex レビューを 1 回実施する。

- [ ] **Step 1: 人間に実行可否を確認する**

`homelab/stacknest/CLAUDE.md` の運用に従い、**起動前に必ず確認する**。ChatGPT Plus の利用枠を消費する別モデル呼び出しであるため、無確認で自動実行しない。

- [ ] **Step 2: 完成 diff に対して Codex レビューを実行する**

対象は `main`（マージ元）から `feature/pocketrt-g1` の HEAD までの全差分。

```bash
cd /Users/yoshiki/SynologyDrive/Claude_code/clinical/projects/rtcalc-ios
git merge-base main HEAD
```

上記で得た commit から HEAD までを対象範囲として `/codex:review` を起動する。

- [ ] **Step 3: 指摘に対応する**

Critical / Important の指摘があれば修正し、テスト 37 件の再通過を確認してからコミットする。Minor は台帳に記録し、対応するかどうかを人間が判断する。

- [ ] **Step 4: main にマージする**

`superpowers:finishing-a-development-branch` に従って統合方法を決める。

---

## 完了条件

以下がすべて満たされたとき G1 達成とする。

- [ ] テスト 37 件が全通過する
- [ ] 開発者本人の iPhone で PocketRT が起動し、4 タブが動作する
- [ ] アプリ名・Bundle ID・アイコンが PocketRT で統一されている
- [ ] プライバシーポリシーが公開 URL で参照できる
- [ ] `STATUS.md` が現状を反映している
- [ ] `playbooks/resume-development.md` のビルドコマンドが PocketRT を参照している（Task 1 のリネーム後、13 箇所が旧名のまま残っており、次回再開時にビルドコマンドが失敗する）
- [ ] Codex レビューを 1 回実施し、Critical / Important の指摘に対応済み

## 次の計画

G1 達成後、実使用を開始してから機能トラックの計画を作成する（spec §3.3 の運用規則に従い、実使用のフィードバックで優先度を確定させるため）。対象は spec §5.1 の確定 2 件（治療中断補正、教育コンテンツ・出典表示）と、実使用で追加された要望である。

### G2（外部テスト提出、8/28 期限）で必要になる作業

本計画には含めない。次の計画で扱う。

- **spec §4.7 の免責・出典強化** — 設定画面からいつでも再表示できる免責文と出典一覧。教育コンテンツ機能と実装を統合する
- **β App Review 用のレビューノート** — 「医療従事者向けの教育・参考ツール。診断・治療判断を行わず、臨床判断は施設プロトコルに従う旨をアプリ内に明示」
- **Beta App Description とテスト対象の説明** — App Store Connect の Test Information に記載
- **外部テストグループの作成と公開リンクの発行** — ポスターに掲載する QR コードの元になる

内部テスト（本計画）は β App Review が不要なため、これらは G1 の前提ではない。
