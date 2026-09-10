# COMMIT_MAP — 旧ハッシュと公開履歴のハッシュの対応

## 0. 公開にあたって履歴から取り除いたもの

開発履歴は、次の 6 点を除いてそのまま公開している（著者判断、2026-09-11）。

| # | 対象 | 扱い |
|---|---|---|
| 1 | `docs/appeal-1.4.2.md` | ファイルごと除去。App Store の審査ガイドライン 1.4.2 に対する反論文で、勤務先の名称を含んでいた |
| 2 | `tools/sync-public.sh` | ファイルごと除去。非公開リポジトリから公開リポジトリへ同期する内部スクリプト |
| 3 | Apple の開発チーム識別子 | 全履歴で空文字に置換。公開版の `project.yml` では以前から空にしていたもの |
| 4 | 個人のメールアドレス 1 件 | 全履歴で、論文が連絡先として公開しているアドレスに置換 |
| 5 | 11 コミットの作者・コミッタ欄のアドレス | 開発機のホスト名を含む機械由来のアドレスだったため、連絡先のアドレスに置換 |
| 6 | 同じ 11 コミットの作者・コミッタ**名** | 表示名を、他の 220 コミットと公開線 30 コミットが使っている `Yoshiki` に揃えた。表記の正規化であり、記載の実質を変えるものではない |

**1 と 2 の除去で 2 つのコミットが差分ゼロになるが、コミットは消していない。**
論文が報告するコミット総数（231）とコミット日（17 日）を動かさないためである。
それらのコミットは、メッセージだけが残り、変更内容を持たない。

### 意図して直さなかったもの

`dev-log.md` の見出しは開発者を「Swift/SwiftUI 既習」と書き、2026-05-24 の実装計画は
「Swift/SwiftUI 経験あり」と書いている。**この記述は事実と異なる。**もとは実装計画の中で
アシスタントが裏取りなく置いた前提で、それが翌日の開発ログに定着したものである。
**記録の忠実さのため、無改変で公開している。**論文の Methods が述べる著者の申告とは矛盾するが、
記録を主張に合わせて書き換えるより、矛盾したまま示して本文で説明するほうが正しいと判断した。
矛盾の扱いは論文本文（Methods および Limitations）を参照。

この表は、論文および開発記録が引用しているコミットハッシュが、公開リポジトリ
`yhi264/pocketrt` のどのコミットに当たるかを示す。ハッシュが変わったのは、開発履歴を
非公開の作業リポジトリから抽出して公開したためである。**上の 6 点を除き、変更の内容・日付・
コミットメッセージ・作者情報には手を入れていない。**

## 1. 公開履歴の構成

`main` は 2 本の線が 1 つのマージコミットで合流した形をしている。

| 線 | コミット数 | 期間 | 出所 |
|---|---|---|---|
| 開発線（第 1 の親） | 231 | 2026-05-24 〜 2026-09-06 | 試作 10 件は旧モノレポの archive、以降 221 件は非公開の作業リポジトリの `app/` |
| 公開線（第 2 の親） | 30 | 2026-07-31 〜 2026-09-06 | 従来の `main`。紹介ページ・LICENSE・CI・英語化。**書き換えていない** |
| 合流 | 1 | 2026-09-10 | ツリーは合流前の `main` と同一 |

**公開線のコミットハッシュは 1 つも変わっていない。**従来の `main` は新しい `main` の祖先で、
既存のリンク・引用はそのまま解決できる。ハッシュが新しくなったのは開発線だけである。

## 2. 論文が引用するハッシュ

### 2.1 Figure 1（コミット日ごとの系列, 17 行）

**17 日のコミット日は、公開履歴の 2026-08-21 までのコミット日と完全に一致する**（過不足なし）。
ハッシュのうち 12 個は直接対応する。残り 5 個は `app/` を触っていないリポジトリ全体のコミット
（論文・臨床文書のみの変更）なので公開履歴には現れない。**5 件とも、同日の直近のアプリ側コミットと**
**`app/` ツリーが 1 バイトも違わない**ことを確認しており、行の数値はその代替コミットで再導出できる。

| # | 日付 | 論文の SHA | 公開履歴の SHA | 対応の種類 |
|---|---|---|---|---|
| 1 | 2026-05-24 | `fa89369` | `49e19e67` | 直接 |
| 2 | 2026-05-25 | `2adc279` | `8c9ad021` | 代替（同日・`app/` ツリー同一の `4020622`） |
| 3 | 2026-05-26 | `66265f0` | `a90839e4` | 直接 |
| 4 | 2026-06-10 | `1a11d9f` | `024874a6` | 直接 |
| 5 | 2026-07-31 | `d482145` | `63c3e9f2` | 代替（同日・`app/` ツリー同一の `55fc94d`） |
| 6 | 2026-08-01 | `f839d1f` | `6a2ea3ab` | 代替（同日・`app/` ツリー同一の `e46e129`） |
| 7 | 2026-08-03 | `9e554fe` | `d68fb390` | 直接 |
| 8 | 2026-08-04 | `9dc7270` | `6206e0f6` | 代替（同日・`app/` ツリー同一の `f86a2af`） |
| 9 | 2026-08-06 | `0a85db8` | `47bd7711` | 直接 |
| 10 | 2026-08-07 | `14b6e46` | `3432a1b8` | 直接 |
| 11 | 2026-08-12 | `68a4c49` | `e0dd5df1` | 代替（同日・`app/` ツリー同一の `a7ced0d`） |
| 12 | 2026-08-14 | `4f8563f` | `06b26cf0` | 直接 |
| 13 | 2026-08-15 | `c852174` | `8f507b28` | 直接 |
| 14 | 2026-08-17 | `7526047` | `18350901` | 直接 |
| 15 | 2026-08-19 | `147d7d1` | `3585cff7` | 直接 |
| 16 | 2026-08-20 | `fc97446` | `ab035722` | 直接 |
| 17 | 2026-08-21 | `06d5bf6` | `d97cd236` | 代替（同日・`app/` ツリー同一の `b2eaeac`） |

### 2.2 Table 1 と Data availability

| 論文の記載 | 旧 SHA | 公開履歴の SHA | 備考 |
|---|---|---|---|
| Table 1 試作（25 May 2026） | `2adc279` | `8c9ad021` | **要注意。**下記 3 節を読むこと |
| Table 1 release build 10（21 Aug 2026） | `b2eaeaca` | `d97cd236` | タグ `v1.0.0-build10` が指す |
| 一次文献の紐づけ（3 Aug 2026） | `f87c16f` | `df52504e` | |
| Data availability のタグ | `8cab379` | `8cab379`（不変） | 公開線の同期コミット。合流後も解決できる |

### 2.3 タグ

| タグ | 合流前の指し先 | 合流後の指し先 | ソースツリーの同一性 |
|---|---|---|---|
| `v1.0.0-build10` | `8cab379`（2026-09-06） | `d97cd236`（2026-08-21） | `PocketRT`・`PocketRTTests`・`PocketRTUITests`・`CHANGELOG.md` が完全一致 |
| `v1.1.0-build11` | `c44a09a`（2026-09-06） | `f4670f89`（2026-09-06） | `PocketRT`・`PocketRTTests`・`PocketRTUITests` が完全一致 |

付け替えた理由は、同期コミットのコミット日（2026-09-06）が App Store での公開日（2026-08-21）より
15 日遅く、読者がそれを開発の日付と読み違えるためである。**旧の指し先も有効なコミットとして残る。**

## 3. 公開履歴に載らなかったコミット

旧モノレポの `clinical/projects/rtcalc-ios` 配下に触れた 26 コミットのうち **16 件**は、
アプリのディレクトリを一切変更していない（学会抄録・参考文献・論文草稿だけの変更）ため、
パスによる抽出で外れた。うち 1 件は純粋なディレクトリ移動で、抽出後は差分が消えて残らなかった。

**このうち `2adc279`（Table 1 の試作アンカー）が含まれる。**このコミットは学会抄録の表題を
書き換えただけで、Swift のコードには一切触れていない。同日の直近のアプリ側コミット
`40206223`（→ 公開履歴の `8c9ad021`）と `app/` ツリーは完全に同一なので、
Table 1 の数値そのものは再導出できる。**論文側で引用先を差し替えるか、脚注で説明するかの判断が要る。**

落ちた 16 件の一覧:

| 旧 SHA | 日付 | 件名 |
|---|---|---|
| `8c13d0f2` | 2026-05-25 | docs: bring decisions.md / roadmap status current through Phase 2.5d ( |
| `1b1cb4c1` | 2026-05-25 | docs(rtcalc-ios): JRS autumn 2026 final abstract + IMRaD paper outline |
| `0c6c54e5` | 2026-05-25 | docs(rtcalc-ios): add annotated bibliography (33 refs, Vancouver) |
| `1e32221f` | 2026-05-25 | docs(rtcalc-ios): IMRaD paper draft01 + Stage 2.5 integrity report |
| `eb7da51c` | 2026-05-25 | docs(rtcalc-ios): refine JRS abstract using draft01 polished prose |
| `5c11100d` | 2026-05-25 | docs(rtcalc-ios): tune JRS abstract for non-coding clinician audience |
| `d3a50215` | 2026-05-25 | docs(rtcalc-ios): conform JRS abstract to official 字数 limits |
| `ab978e88` | 2026-05-25 | docs(rtcalc-ios): switch abstract worked example from scheduler to EQD |
| `595fde79` | 2026-05-25 | docs(rtcalc-ios): blur numeric example to category-level statement |
| `c0b0b0e0` | 2026-05-25 | docs(rtcalc-ios): rephrase final results sentence for clinician readab |
| `938e53aa` | 2026-05-25 | docs(rtcalc-ios): drop ambiguous "ガイドライン準拠" and future-plans sentence |
| `a2f45907` | 2026-05-25 | docs(rtcalc-ios): clarify the ambiguous "計画" reference |
| `ed0bd2ac` | 2026-05-25 | docs(rtcalc-ios): remove remaining ガイドライン準拠 in 目的 section |
| `2adc279f` | 2026-05-25 | docs(rtcalc-ios): retitle abstract to "生成AI支援... 業務補助iOSアプリ試作の初期経験" |
| `c30cfa6b` | 2026-05-26 | docs(rtcalc-ios): rephrase final results sentence for clinician readab |
| `bfcf40a7` | 2026-05-26 | docs(rtcalc-ios): remove proper noun 放治電卓 / HochiDentaku from abstract |

## 4. 全対応表（開発線 224 行）

`src` は抽出元。`archive` は旧モノレポ（`.git-archive-20260610-old-monorepo`）、
`private` は非公開の作業リポジトリ。

| src | 旧 SHA | 公開 SHA | 日付 | 件名 |
|---|---|---|---|---|
| archive | `fa89369d` | `49e19e67` | 2026-05-24 | docs(rtcalc-ios): add design spec and 4-day implementation plan |
| archive | `904e77f8` | `0d3c9e0a` | 2026-05-25 | feat(rtcalc-ios): scaffold + LQCore (TDD, 19 tests pass) + 23 presets |
| archive | `82656343` | `b9153028` | 2026-05-25 | feat(rtcalc-ios): TabView app + 3 tabs (Simple/Multi/OAR) + disclaimer |
| archive | `a74e4bb2` | `1595a197` | 2026-05-25 | docs(rtcalc-ios): add screenshots for JRS abstract submission |
| archive | `43db3f50` | `85f50251` | 2026-05-25 | docs(rtcalc-ios): add dev-log metrics and JRS autumn 2026 abstract dra |
| archive | `b3a959ec` | `a7ed202b` | 2026-05-25 | fix(rtcalc-ios): OAR conversion total dose to 2 decimal places |
| archive | `6670f5dc` | `49f7b65f` | 2026-05-25 | feat(rtcalc-ios): add HolidayProvider + ScheduleCalculator (TDD) |
| archive | `0b367379` | `93f0e2b2` | 2026-05-25 | feat(rtcalc-ios): add Schedule tab (Tab 4) — treatment scheduling |
| archive | `40206223` | `8c9ad021` | 2026-05-25 | docs(rtcalc-ios): update dev-log with Schedule feature additions |
| archive | `66265f04` | `a90839e4` | 2026-05-26 | docs(rtcalc-ios): post-submission status, roadmap, playbooks |
| private | `1a11d9f9` | `024874a6` | 2026-06-10 | chore: init rtcalc-ios as independent repo (clean start; history in ar |
| private | `6a4c57d0` | `3c2338c0` | 2026-07-31 | docs(rtcalc-ios): PocketRT Phase 2 設計仕様を追加 |
| private | `961f6029` | `069a601f` | 2026-07-31 | docs(rtcalc-ios): G1（実機投入）の実装計画を追加 |
| private | `978e1240` | `998d1f5b` | 2026-07-31 | refactor(rtcalc-ios): アプリ名を PocketRT にリネーム |
| private | `3fe879cd` | `c33aeb83` | 2026-07-31 | docs(rtcalc-ios): ASC 登録の前倒しと Codex レビューを計画に反映 |
| private | `1bd0f2da` | `92a234a7` | 2026-07-31 | test(rtcalc-ios): upcomingEntries の回帰テスト 5 件を追加 |
| private | `28d2f870` | `0a6177cc` | 2026-07-31 | fix(rtcalc-ios): startDate の初期値も注入した clock を使うよう修正 |
| private | `7dbaa26f` | `8dc94338` | 2026-07-31 | chore(rtcalc-ios): TestFlight 配布用のビルド設定を追加 |
| private | `65869d37` | `816b146f` | 2026-07-31 | docs(rtcalc-ios): Task 3 Step 5（開発ビルドでの署名確認）を削除 |
| private | `7c49858a` | `b4324bd3` | 2026-07-31 | docs(rtcalc-ios): プライバシーポリシーを公開し原本を記録 |
| private | `4821079c` | `54fbfb8a` | 2026-07-31 | docs(rtcalc-ios): 学会名の誤字を修正し正式名称・会期を記録 |
| private | `c19d0ce1` | `7bae2d95` | 2026-07-31 | fix(rtcalc-ios): Info.plist のバージョンをビルド設定から参照するよう修正 |
| private | `dd7b642f` | `1275250e` | 2026-07-31 | feat(rtcalc-ios): アプリアイコンを追加 |
| private | `ab54e1cb` | `faab828b` | 2026-07-31 | fix(rtcalc-ios): iPhone 専用に指定して App Store の検証エラーを解消 |
| private | `55fc94d2` | `63c3e9f2` | 2026-07-31 | docs(rtcalc-ios): STATUS/playbooks/dev-logを2026-07-31時点に更新 |
| private | `2f41c5ac` | `2989e4bc` | 2026-08-01 | fix(rtcalc-ios): 外部レビュー(Codex)の指摘を反映 |
| private | `e46e129e` | `6a2ea3ab` | 2026-08-01 | docs(rtcalc-ios): 公開時に Team ID を除く手順を記録 |
| private | `cc11848f` | `b103ce2c` | 2026-08-03 | 決定: 治療中断補正を実装しない（文献調査の結果） |
| private | `c1b6c7ec` | `2d7336b7` | 2026-08-03 | spec: Phase 2b 設計仕様（出典表示・ローカライズ・SBRT品質指標・3ヶ月カレンダー） |
| private | `c1881f81` | `2c237188` | 2026-08-03 | docs: データ出典台帳を追加（ブロッキングタスク B1-B3 の調査結果） |
| private | `d3090a2b` | `a4c5c398` | 2026-08-03 | docs: 出典未特定5件の暫定対応を決定し、派生バックログを spec に追加 |
| private | `255fe9bc` | `3b7d8b64` | 2026-08-03 | plan: Phase 2b 実装計画（全12タスク） |
| private | `f87c16fd` | `df52504e` | 2026-08-03 | feat: プリセットに一次文献の書誌情報を紐づけ |
| private | `111b04ff` | `8116bcd1` | 2026-08-03 | fix: テストターゲットに GENERATE_INFOPLIST_FILE を設定 |
| private | `f6379355` | `42084c39` | 2026-08-03 | docs: 1プリセット=複数出典のデータモデルを決定し計画に反映 |
| private | `12cc428e` | `e97ad10a` | 2026-08-03 | fix: プリセットが複数の出典を持てるようにした |
| private | `3d6f144c` | `5dacfadf` | 2026-08-03 | docs: 計画 Task 11 のテストヘルパを複数出典モデルに追従 |
| private | `96e9288c` | `13095505` | 2026-08-03 | feat: 情報画面を新設し各タブから ⓘ で開けるようにした |
| private | `1e3a1ecd` | `6ce8b1eb` | 2026-08-03 | docs: Task 3 が Task 2 と同時実装された経緯を計画に記録 |
| private | `4cc1f44e` | `449b90b7` | 2026-08-03 | docs: 計画 Task 5 の対象箇所を実測で修正 |
| private | `90bbad90` | `5b135ec4` | 2026-08-03 | refactor: String Catalog を導入しロケール固定を除去 |
| private | `882f4fab` | `056dac32` | 2026-08-03 | feat: SBRT 品質指標の計算を追加 |
| private | `346fab19` | `7e16a668` | 2026-08-03 | feat: RTOG 0813/0915 の適合性判定表を追加 |
| private | `2843faef` | `e33e824b` | 2026-08-03 | feat: SBRT 品質指標タブを追加 |
| private | `c93ae261` | `2cfdeda9` | 2026-08-03 | fix: 判定を出せない場合にも判定表の出典を表示する |
| private | `642693b3` | `faa40e1d` | 2026-08-03 | feat: カレンダー表示用の月グリッド生成を追加 |
| private | `a5681ede` | `259fcebc` | 2026-08-03 | feat: 予定タブに3ヶ月カレンダーを追加 |
| private | `9e554fec` | `d68fb390` | 2026-08-03 | docs: 計画 Task 10 の Interfaces から不要な includeWeekends を削除 |
| private | `37d5d5e7` | `f14b6092` | 2026-08-04 | fix: カレンダーの月見出しのタイムゾーンと曜日ラベルのロケール |
| private | `44aa8e1e` | `864b2f1a` | 2026-08-04 | feat: プリセット由来の計算結果に出典を併記 |
| private | `5f89a3df` | `8cd173b0` | 2026-08-04 | fix: 出典表示の文字列連結をやめ String Catalog に載るようにした |
| private | `22dc35ad` | `4ef0b659` | 2026-08-04 | fix: 最終レビュー指摘の反映 |
| private | `e5f9f3ab` | `5b97c9dd` | 2026-08-04 | fix: 適用範囲外の判定を減光しない |
| private | `a4d0eb36` | `05bd43b7` | 2026-08-04 | docs: 手動テストのチェックリストを追加 |
| private | `0470e6d4` | `50bfcf4f` | 2026-08-04 | chore: バージョンを 0.9.1 / build 2 に更新 |
| private | `9466ab1b` | `e0fbb097` | 2026-08-04 | docs: smoke の実行結果を記録し、抽出された文字列をコミット |
| private | `30f499ad` | `65ec7d24` | 2026-08-04 | docs: 「本アプリが扱わないこと」章の削除判断を撤回し判断保留に戻す |
| private | `4165946a` | `e6cb8085` | 2026-08-04 | fix: 外部レビュー（Codex）指摘の反映 |
| private | `f474379a` | `32218534` | 2026-08-04 | docs: Codex 指摘に対応する手動テスト項目を追加 |
| private | `4c4cc453` | `434c7c42` | 2026-08-04 | docs: Phase 2b 完了を STATUS / ROADMAP / dev-log に反映 |
| private | `576a9d14` | `46fdf797` | 2026-08-04 | docs(app): 解説文の精度と表記を修正 |
| private | `7e672401` | `822a2702` | 2026-08-04 | feat: デザイン監査の指摘と手動テストの改善を反映 |
| private | `05f18e6d` | `93b36e00` | 2026-08-04 | fix: カレンダーの記号と凡例を String Catalog に載るようにした |
| private | `f86a2af5` | `6206e0f6` | 2026-08-04 | docs: ローカライズ取りこぼしの機械的検査を手順書に追加 |
| private | `f851a74c` | `c0ae590e` | 2026-08-06 | docs: 変更履歴を CHANGELOG.md に整備 |
| private | `3ada6d36` | `6e45a3da` | 2026-08-06 | spec: ローカライズ基盤（D3a）の設計仕様 |
| private | `b680842c` | `fc75bb01` | 2026-08-06 | spec: 型変更の対象から漏れていた FractionationPreset.note を追加 |
| private | `75d0e1f2` | `46ffa8e1` | 2026-08-06 | plan: ローカライズ基盤（D3a）の実装計画（全6タスク） |
| private | `35192f6f` | `997fb2f7` | 2026-08-06 | fix: 文字列抽出を有効にし、String Catalog をコードと同期した |
| private | `17f88060` | `5a5a8a1f` | 2026-08-06 | chore: project.yml の変更を反映して .xcodeproj を再生成した |
| private | `4da00a71` | `ec705d1b` | 2026-08-06 | fix: sync-strings.sh のエラー処理を pipefail/set -e 下で機能するよう修正 |
| private | `f435254f` | `918c86b9` | 2026-08-06 | refactor: プリセットの表示文字列を LocalizedStringResource にした |
| private | `7cd1bed3` | `bcb3b969` | 2026-08-06 | refactor: 出典未特定の注記を LocalizedStringResource にした |
| private | `d21f8881` | `a312c6dd` | 2026-08-06 | refactor: 解説セクションの見出しと本文を LocalizedStringResource にした |
| private | `0381fb1c` | `b50d8792` | 2026-08-06 | chore: 型変更を反映して String Catalog を再同期した |
| private | `f9ce10c0` | `f321734f` | 2026-08-06 | refactor: 共有ビュー部品と祝日名をローカライズ可能にした |
| private | `c058cf4c` | `450ea8de` | 2026-08-06 | chore: 共有ビュー部品と祝日名の追加を反映して String Catalog を再同期した |
| private | `2dac474c` | `bda2326b` | 2026-08-06 | fix: 残っていた2箇所の抽出漏れを解消した |
| private | `f6224ec2` | `ad0a8735` | 2026-08-06 | chore: 抽出漏れの解消を反映して String Catalog を再同期した（249 件） |
| private | `fbc3b80c` | `c659e49a` | 2026-08-06 | docs: String Catalog の同期手順と抽出漏れ検査を手順書に追加し、CHANGELOG を更新した |
| private | `1e65e767` | `9f5c8f16` | 2026-08-06 | fix: 同期スクリプトの失敗検出を3経路とも実効化した（Codex レビュー指摘） |
| private | `61b2221d` | `e2d34f02` | 2026-08-06 | fix: 解説画面の Section を Xcode 16.4 でも通る形に直した |
| private | `155554c7` | `80eb1e55` | 2026-08-06 | docs: CI 検査を包含に変えた経緯を spec に記録 |
| private | `d25904b6` | `56a8ba08` | 2026-08-06 | docs: 出典未特定のプリセットを JASTRO ガイドライン 2020 と PubMed で照合した |
| private | `e55f8866` | `d2ad405a` | 2026-08-06 | refactor: ガイドラインに明記されていない線量分割プリセットを削除した |
| private | `0dae0014` | `3bca2cc1` | 2026-08-06 | spec: 自施設プリセット（D1）の設計仕様 |
| private | `5684036f` | `a6c2f958` | 2026-08-06 | docs: プリセットの整理と出典の確定を CHANGELOG に記録した |
| private | `5186b003` | `9a6d32c1` | 2026-08-06 | spec: 自施設プリセット適用時の帰属表示を追加 |
| private | `8f998597` | `c3fffde7` | 2026-08-06 | plan: 自施設プリセット（D1）の実装計画（全9タスク） |
| private | `eb3fa14b` | `dadb032b` | 2026-08-06 | refactor: 内蔵プリセットに言語非依存の安定キーを与えた |
| private | `4ecbbfcb` | `92095226` | 2026-08-06 | feat: 出典の状態を 3 段階（一次文献・ガイドライン・根拠不明）にした |
| private | `fc4fc204` | `1ff0539f` | 2026-08-06 | feat: 自施設プリセットの型と永続化を追加した |
| private | `6d4d8fb1` | `ef05ce6e` | 2026-08-06 | plan: 無音のデータ消失経路を塞ぐよう Task 3 と Task 5 を訂正した |
| private | `b989f0a2` | `300b2947` | 2026-08-06 | fix: InstitutionalPresetStore.load() が壊れたファイルを空と誤認する経路を塞いだ |
| private | `ba03b83c` | `8305f754` | 2026-08-06 | refactor: プリセットの適用経路を PresetSelection に一本化した |
| private | `aa42d94c` | `ee55fe13` | 2026-08-06 | test: プリセット帰属の仕様と合算タブの適用をテストで固定した |
| private | `acd5cada` | `ae526bf4` | 2026-08-06 | fix: 表示文字列の丸めで帰属が消えるバグを直した |
| private | `f98d6c14` | `abd9d5ef` | 2026-08-06 | feat: 選択シートに自施設のプロトコル節を足した |
| private | `839db432` | `73ee7376` | 2026-08-06 | plan: 読み込み失敗を利用者に伝える処理を Task 6 に追加した |
| private | `14915aa8` | `11800c00` | 2026-08-06 | feat: 自施設プリセットの編集画面を追加した |
| private | `a76cdf60` | `d8f38ab4` | 2026-08-06 | plan: 読み込みを壊れた保存ファイルからの復旧手段として扱うよう Task 7 を訂正した |
| private | `39eed6be` | `729c5c13` | 2026-08-06 | fix: 削除に確認を挟み、境界値のテストとエラー表示位置を直した |
| private | `c97dcafe` | `7db444d6` | 2026-08-06 | plan: loadFailure の波及を Task 8 と 9 にも反映した |
| private | `48ac4776` | `81ba59ea` | 2026-08-06 | feat: 自施設プリセットの書き出しと読み込みを追加した |
| private | `955d2860` | `aacfbbc4` | 2026-08-06 | plan: Task 7 の Files 一覧から変更しないファイルを外した |
| private | `3934f3f5` | `4c9129c7` | 2026-08-06 | fix: 読み込みが無言で終わる経路を塞ぎ、詰み状態の不変条件を固定した |
| private | `ea1bfe16` | `1e5e57db` | 2026-08-06 | fix: fileImporter のキャンセル判定を削除した |
| private | `54d4969c` | `9119b999` | 2026-08-06 | docs: 実測していない前提を断定していたコメントを直した |
| private | `bd079500` | `d5f60745` | 2026-08-06 | docs: fileImporter のキャンセル挙動に根拠を添えた |
| private | `449a5547` | `b7ba4f90` | 2026-08-06 | feat: 出典一覧に自施設のプロトコル節を足した |
| private | `0a85db80` | `47bd7711` | 2026-08-06 | docs: 自施設プリセットの手動テストと CHANGELOG を追加した |
| private | `e0ff5490` | `9a942c97` | 2026-08-07 | docs: 手動テスト手順書の見出し階層を直した |
| private | `2cddf049` | `0840b7fa` | 2026-08-07 | fix: 範囲外の線量で regimenLabel がクラッシュする経路を塞いだ |
| private | `a359f833` | `f9eed35d` | 2026-08-07 | chore: String Catalog を同期し、プロジェクトを xcodegen で再生成した |
| private | `a4231cf8` | `0ad10394` | 2026-08-07 | fix: 読み取り失敗を「ファイルなし」と誤認する経路を塞いだ |
| private | `5017f7b9` | `5c9b28f3` | 2026-08-07 | chore: String Catalog を同期した（読み取り不能時の警告文言） |
| private | `97fce156` | `671424a0` | 2026-08-07 | fix: 保存先が取れないとき一時ディレクトリへ黙って書く経路を塞いだ |
| private | `36e4d73d` | `01fcc464` | 2026-08-07 | chore: String Catalog を同期した（保存先未確保時の警告文言） |
| private | `d21328be` | `117242d7` | 2026-08-07 | fix: プリセット選択画面が読み込み失敗を利用者に伝えていなかった |
| private | `ff72ef9d` | `43ee5ba9` | 2026-08-07 | fix: 読み込んだ内容の扱いを取り込み前に明示するようにした |
| private | `850b2654` | `6e9595e0` | 2026-08-07 | chore: String Catalog を同期した（読み込み確認ダイアログの文言） |
| private | `841f4c11` | `83a74fd8` | 2026-08-07 | fix: 修正 1-b の残り 7 箇所を DoseFormat に統一した |
| private | `b89c7795` | `23a40d24` | 2026-08-07 | fix: convertConstraint の Int 変換が呼び出し元の検証だけに依存していた |
| private | `080817dd` | `e8342a71` | 2026-08-07 | fix: 保存先が無い端末で読み込みが「復旧成功」と偽って登録を消す経路を塞いだ |
| private | `d4d52330` | `08023207` | 2026-08-07 | chore: String Catalog を同期した（storeUnavailable の警告文言） |
| private | `04b76e9e` | `a8d42225` | 2026-08-07 | fix: LocalizedStringKey の内部表現が予定タブに露出していた |
| private | `14b6e467` | `3432a1b8` | 2026-08-07 | chore: String Catalog を同期した（"%@ (%lld)" → " (%lld)"） |
| private | `a7ced0d0` | `e0dd5df1` | 2026-08-12 | docs: Codex レビュー以降の修正を CHANGELOG と引き継ぎ書に反映した |
| private | `849e1851` | `65961033` | 2026-08-14 | chore: バージョンを 0.10.0 / build 3 に上げた |
| private | `6ebd06a1` | `8f030abe` | 2026-08-14 | docs: 手動確認の実行結果を記録した |
| private | `c7c53c76` | `72441753` | 2026-08-14 | fix: 逸脱判定の根拠がアプリ内から確認できなかった |
| private | `80577127` | `260e452e` | 2026-08-14 | fix: どの群に対する判定基準なのかが読み取れなかった |
| private | `579bfde8` | `afcda3de` | 2026-08-14 | fix: RTOG 0915 が検討していない 2・3 分割を一致と表示していた |
| private | `13c892ea` | `1b5a842f` | 2026-08-14 | fix: 検討されていない線量分割を「プロトコルに一致」と判定していた |
| private | `78c614dc` | `e5684c89` | 2026-08-14 | fix: プロトコルの選択肢が試験番号しか示していなかった |
| private | `64703b23` | `460c181f` | 2026-08-14 | fix: 見出しを「指標プロトコル」にし、選択をプルダウンに戻した |
| private | `410b9b12` | `921306ae` | 2026-08-14 | fix: 換算タブの名称を実態に合わせ、元の BED / EQD2 を表示した |
| private | `d618213c` | `7c029946` | 2026-08-14 | refactor: 換算機能の型名とファイル名を実態に合わせた |
| private | `2dda3f2c` | `c53c2ab3` | 2026-08-14 | docs: 品質タブと換算タブの変更を CHANGELOG に反映した |
| private | `1ef7e89a` | `21749384` | 2026-08-14 | docs: 2026-08-14 の手動確認の結果を記録した |
| private | `c6776dab` | `6b991c25` | 2026-08-14 | spec: 自施設の判定基準（D2）の設計仕様 |
| private | `8dafd2d0` | `23f36a4f` | 2026-08-14 | plan: 自施設の判定基準（D2）の実装計画（全 8 タスク） |
| private | `ced8b8a3` | `cf8ab2ef` | 2026-08-14 | feat: D2 Task1 型と検証（CustomProtocol / MetricThreshold / CustomProtocolV |
| private | `c3f28c55` | `c2d96d35` | 2026-08-14 | spec: 検証の抜けを補い、エラーの粒度の要件を明記した |
| private | `ca4f8f46` | `c8f5b76b` | 2026-08-14 | fix: 範囲外エラーに MetricKey を持たせ、どの指標かをメッセージで名指しする |
| private | `d60e3f85` | `0940e7d7` | 2026-08-14 | fix: 範囲説明の整形を DoseFormat.plainString に寄せ、素の Int(Double) を排除する |
| private | `2a819f09` | `cd8ee9be` | 2026-08-14 | docs: 頭部定位照射の逸脱判定基準を原典から逐字転記した |
| private | `0a006140` | `6d2a473b` | 2026-08-14 | spec: 頭部定位照射の逸脱判定（D4）と、D2 の両側判定への改定 |
| private | `af1fa186` | `fb60009d` | 2026-08-14 | docs: 追加入手の 2 本を照合し、判定根拠にならないことを記録した |
| private | `d098f5ab` | `01085a89` | 2026-08-14 | spec: GI の限界についての但し書きを D4 に取り込んだ |
| private | `560bb8f1` | `99cff9a3` | 2026-08-14 | test: plainString の安全性をテストで固定した |
| private | `fcdee1d9` | `60910c70` | 2026-08-14 | feat: D2 Task2 自施設の判定基準の永続化（CustomProtocolStore）を追加 |
| private | `b088422c` | `fb5001e6` | 2026-08-14 | docs: D1/D2 の永続化 store 2 ファイルに相互参照コメントを追加した |
| private | `18574588` | `b30d13c1` | 2026-08-14 | feat: D2 Task3 自施設の判定基準のモデル層（CustomProtocolStoreModel）を追加 |
| private | `ba9376b4` | `ecdf11be` | 2026-08-14 | spec: 復旧経路の欠落を補った（仕様の欠陥） |
| private | `8f9b50ea` | `fc38f9d4` | 2026-08-14 | fix: D2 Task3 失敗の種類ごとに復旧経路を分ける（仕様 §4.4） |
| private | `566ca430` | `6efd5bd8` | 2026-08-14 | feat: D2 Task4 ConformityCriteria.judge を両側判定に拡張（仕様 §2.3 改定） |
| private | `705ab566` | `f60c053f` | 2026-08-14 | spec: 安全側に倒す方針の適用範囲を明記した |
| private | `71bdb54c` | `30d22dfe` | 2026-08-14 | fix: D2 Task4 下限側の lowerNone 境界を含むように修正（原典の明示に合わせる） |
| private | `53a48cb6` | `c996852b` | 2026-08-14 | spec/plan: V20 を外し、欠けていた判定の配線を Task 5.5 として追加した |
| private | `40243097` | `a1323bf4` | 2026-08-14 | plan: Task 1 に残っていた v20 の記述と、タスク数の数え方を直した |
| private | `5744b980` | `90a3e94f` | 2026-08-14 | feat: D2 Task5 ProtocolSelection を利用者定義を含む形に再構成する |
| private | `4f8563fa` | `06b26cf0` | 2026-08-14 | feat: D2 Task5.5 選択中のプロトコルに応じて判定の基準を切り替える |
| private | `20222c81` | `f9305ac4` | 2026-08-15 | test: D2 Task5.5 limits の防波堤（.builtIn 限定）をテストで固定した |
| private | `685fe1be` | `e9273139` | 2026-08-15 | feat: D2 Task5.5 .custom の帰属文言を前倒しで追加する（判定と帰属は一体） |
| private | `c5e97a6b` | `a1aff69c` | 2026-08-15 | feat: D2 Task6 自施設の判定基準の編集画面（CustomProtocolEditorView）を追加 |
| private | `fdd4021d` | `c5d773bd` | 2026-08-15 | feat: D2 Task7 出典一覧に自施設の基準（利用者定義）の小節を足す |
| private | `8af07448` | `724150ea` | 2026-08-15 | docs: D2 Task8 仕上げ — 手動テスト §1.6 と CHANGELOG を追加 |
| private | `101311d8` | `a0dea3d8` | 2026-08-15 | plan: 頭部定位照射の逸脱判定（D4）の実装計画（全 3 タスク） |
| private | `49c389c6` | `7de847b2` | 2026-08-15 | fix: D2レビュー指摘 .customの判定パネルに登録した閾値を表示する |
| private | `d2cc0c3d` | `2b817bf7` | 2026-08-15 | docs: D2レビュー指摘 CustomProtocolStore.load() に検証未実施の注記を追加 |
| private | `511a822c` | `11bbc629` | 2026-08-15 | docs: 保存データ破損時の手動テスト手順に前提を書き足した |
| private | `53ac136b` | `25b8eb8a` | 2026-08-15 | fix: 実バグ .customが値のコピーを保持し削除・編集に追随しない事故を修正 |
| private | `08ef57ea` | `d295ccbb` | 2026-08-15 | docs: 2026-08-15 の手動確認の結果と、手順の実地検証を記録した |
| private | `c8521742` | `8f507b28` | 2026-08-15 | docs: D2 の手動確認を完了として記録した |
| private | `c09649cf` | `d9af7150` | 2026-08-17 | spec/plan: MDPD の上限が境界を含むことを明記した（計画の誤り） |
| private | `de360d32` | `1b1eb04c` | 2026-08-17 | feat: 頭部定位照射（Shaw 1993）の判定基準とプロトコルを追加 |
| private | `1342ecba` | `62468f71` | 2026-08-17 | feat: 頭部定位照射で判定していない基準・限界・年代を明示する |
| private | `28d00f9c` | `65fc7c1a` | 2026-08-17 | docs: 頭部定位照射の手動確認手順と変更履歴を追記した（D4 仕上げ） |
| private | `44c8ca7d` | `a515d207` | 2026-08-17 | fix: 頭部定位照射の許容値キャプションが判定の不等号と食い違っていた |
| private | `3fd8ac98` | `27f71847` | 2026-08-17 | fix: 品質タブ判定パネルの注記を整理し、肺SBRT専用の注記の漏れを直す |
| private | `3738ba68` | `8713f3d5` | 2026-08-17 | docs: 注記の出し分けの目視項目を §1.7 に追加した |
| private | `be20aca8` | `fd595ed7` | 2026-08-17 | fix: 判定カードの背景がプロトコルによって違っていたのを揃えた |
| private | `7d890729` | `418a68a2` | 2026-08-17 | docs: §1.7 の目視確認を通過として記録し、依頼書の誤りを訂正した |
| private | `4be85363` | `2501e03a` | 2026-08-17 | docs: 本日の利用者から見える変更を CHANGELOG に反映した |
| private | `504fe95b` | `16e28160` | 2026-08-17 | docs: App Store Connect 提出用の記入内容をまとめた |
| private | `75260470` | `18350901` | 2026-08-17 | fix: プライバシーポリシーの公開先を /privacy/ に移し、アプリ内リンクを合わせた |
| private | `e9fa4b88` | `edeb2a2f` | 2026-08-19 | docs: 正式版の掲載情報の草案を書いた |
| private | `41255a20` | `217866e7` | 2026-08-19 | chore: ビルド番号を実際に配布した 5 に合わせた |
| private | `f8422564` | `d26bd0dc` | 2026-08-19 | feat: 自施設の判定基準にも書き出しと読み込みを付けた |
| private | `10df7074` | `74e66926` | 2026-08-19 | fix: 数値キーパッドを閉じられるようにし、提出用の絵を撮り直した |
| private | `4a9397ae` | `c5904ceb` | 2026-08-19 | docs: 価格を無料に決め、掲載情報を全項目そろえた |
| private | `ef112a52` | `2eb14ca6` | 2026-08-19 | docs: build 6 のテスト内容を書いた |
| private | `86cc30ae` | `38395eb8` | 2026-08-19 | fix: 数値入力欄の左端を揃えた |
| private | `822a4607` | `06d9ad5a` | 2026-08-19 | fix: 数値入力欄の幅と右端を整えた |
| private | `7cad5e76` | `d7d6280d` | 2026-08-19 | fix: 数値入力欄をラベル左端・入力欄右端の両端揃えにした |
| private | `147d7d1b` | `3585cff7` | 2026-08-19 | docs: スクリーンショットの並びをタブ順に確定した |
| private | `4890ce53` | `d24abbd9` | 2026-08-20 | chore: ビルド番号を 7 に上げた |
| private | `268d52b7` | `2517c37b` | 2026-08-20 | chore: 分割したスキームを追跡対象に入れた |
| private | `d1ed59c4` | `1b4287b9` | 2026-08-20 | docs: テスト内容を build 7 用にし、入力欄の修正を足した |
| private | `1d6e98d7` | `f4360f4e` | 2026-08-20 | docs: JASTRO 放射線治療計画ガイドラインの参照を 2024 年版にした |
| private | `736d5c99` | `3a54d9e0` | 2026-08-20 | docs: 2024 年版での確認結果を反映し、FAST-Forward の例外扱いを外した |
| private | `fc974463` | `ab035722` | 2026-08-20 | chore: ビルド番号を 8 に上げ、テスト内容を合わせた |
| private | `b146ade7` | `5c5041da` | 2026-08-21 | feat: プライバシーマニフェストを追加し、1.0.0 (9) にした |
| private | `56a1d34d` | `d6b388c3` | 2026-08-21 | docs: App 審査に関する情報の記入内容を用意した |
| private | `ab35392c` | `c8b5cedc` | 2026-08-21 | docs: App Store 説明文の合算・換算の記述を事実に合わせた |
| private | `dce9a2cb` | `1cc6dcb5` | 2026-08-21 | fix: 合算タブの α/β をコースごとではなく画面に 1 つにした |
| private | `b2eaeaca` | `d97cd236` | 2026-08-21 | docs: 説明文とテスト内容を build 10 の実装に合わせた |
| private | `0f393edf` | `b290976b` | 2026-08-24 | fix: スクショ撮影がシミュレータを起動したまま残す問題を塞いだ |
| private | `3ac415af` | `d461222f` | 2026-08-27 | docs: Guideline 1.4.2 リジェクトへの反論をまとめた |
| private | `477c0e0e` | `05bda475` | 2026-08-27 | docs: 1.4.2 反論に App Store の前例と通話依頼の手を足した |
| private | `9be18ac9` | `78b1f8ba` | 2026-09-05 | 脳転移 SRS 20 Gy/1 回の出典を RTOG 90-05 から JLGK0901 へ付け替え |
| private | `fb39ffde` | `e0b056de` | 2026-09-05 | 英語ローカライズ（UI 396 件・App Store 掲載情報・スクリーンショット） |
| private | `f16b8756` | `806eab8d` | 2026-09-05 | バージョン番号の整合を機械で確かめる（tools/check-version.sh） |
| private | `bb913350` | `007c323b` | 2026-09-06 | 公開リポジトリへの同期を自動化する（tools/sync-public.sh） |
| private | `43f8415c` | `c595db8f` | 2026-09-06 | 出典台帳から内部ファイル名を外し、20 Gy の発見の経緯を明記する |
| private | `7b9ed02f` | `224ba7c3` | 2026-09-06 | 公開されるコメントから、追えない内部参照を外す |
| private | `7f5b858d` | `d8b0e52f` | 2026-09-06 | テストの言語を日本語に固定する（英語ロケールで 44 件落ちていた） |
| private | `88ff035c` | `7dada137` | 2026-09-06 | 提出前のゲートを作る（tools/check-release-ready.sh） |
| private | `4fef2a68` | `bd9ab008` | 2026-09-06 | 1.1.0（build 11）の提出用の記入内容と手順を用意する |
| private | `80fa5e4d` | `ab49a565` | 2026-09-06 | 日本語のプロモーションテキストを確定し、学会の情報を記録する |
| private | `3c1b7f54` | `06361bb5` | 2026-09-06 | 公開中の説明文が草案より古く、アプリの警告と食い違うことを記録する |
| private | `4ecf1cdb` | `f67accff` | 2026-09-06 | 1.1.0 の貼り付け用シートを独立文書にする（docs/store-1.1.0-paste.md） |
| private | `8ba0de7e` | `f4670f89` | 2026-09-06 | 1.1.0（build 11）の提出を記録し、CHANGELOG の見出しを立てる |

