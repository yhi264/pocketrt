# App Store Connect 提出用の記入内容

**このファイルは公開リポジトリに同期されない**（同期対象は `docs/data-sources.md` のみ）。

対象ビルド: **0.10.0 / build 3**
作成: 2026-08-17

---

## 第 1 段階: 外部 TestFlight（ベータ配布）

### 場所

```
マイ App → PocketRT → TestFlight タブ → 左サイドバー「テスト情報」
```

### ベータ版 App の説明（テスターに見える / 4000 字まで）

```
放射線治療の線量計算を手元で行うための参考ツールです。

主な機能
・BED / EQD2 の計算（線形二次モデル）
・複数コースの線量合算
・OAR 線量の分割変更にともなう換算
・治療期間の予測と進捗の確認
・SBRT の品質指標（適合性・均一性・勾配）と逸脱判定

対象は放射線腫瘍医と医学物理士です。すべて端末内で動作し、ネットワーク通信も
データ収集も行いません。

本アプリは教育および参考を目的としたものであり、診断または治療の判断を行うもの
ではありません。計算結果は数理モデルに基づく参考値です。治療方針は各施設の
プロトコル、最新のガイドライン、担当医師と医学物理士の判断によって決定して
ください。医療機器としての承認または認証は受けていません。

不具合や気づいた点は TestFlight のフィードバック機能からお知らせください。
とくに、判定の根拠が画面から確認できるか、表示と実際の計算が食い違っていないか
という観点でのご指摘が有用です。
```

### フィードバックメール

```
yhiraki@gmail.com
```

※ 受け取れるアドレスであることを確認してから入力する。

### マーケティング URL

**空欄にする。** 任意項目である。

ルート（`/pocketrt/`）はいま最小の案内ページで、機能紹介もスクリーンショットも無い。
マーケティング URL に指定すると、App Store から来た人がアプリの説明を得られない。
紹介ページを作ってから指定する。

### プライバシーポリシー URL（**外部配信では必須**）

```
https://yhi264.github.io/pocketrt/privacy/
```

※ 2026-08-17 に `/pocketrt/` から `/pocketrt/privacy/` へ移設した。
ルートには 404 を出さないための案内ページを残してある（**自動リダイレクトはしない。**
リダイレクトを置くと、将来ルートをマーケティング URL にしたときにポリシーへ
飛んでしまう）。

### ベータ版 App 審査情報（審査官に見える）

```
サインインが必要        いいえ（ログイン機能が無いため）
連絡先（名）            ★記入
連絡先（姓）            ★記入
電話番号                ★記入
メールアドレス          ★記入
```

**メモ（Notes）** — Guideline 1.4.2 の類推適用を予防する目的。§3.2.1 の英文をそのまま使う。

```
This app is a reference calculator for RADIATION dose in radiation oncology
(biologically effective dose, BED, and equivalent dose in 2 Gy fractions, EQD2).
It is NOT a drug dosage calculator — it does not compute or recommend any
medication dose, and it does not interact with any drug database.

Intended users are radiation oncology professionals (radiation oncologists and
medical physicists), not patients.

Methodology and data are disclosed in the app: the in-app Information screen
shows every formula used (linear-quadratic model), and the reference list cites
the primary literature with PubMed IDs for each built-in fractionation preset.

A disclaimer is presented on first launch and requires explicit consent. It
states that the app is for educational and reference purposes, that results do
not constitute clinical decisions, and that treatment decisions must be made
using institutional protocols, current guidelines (JASTRO / NCCN / ESTRO), and
the judgment of the attending physician and medical physicist. The disclaimer
remains readable from the Information screen after consent.

The app works entirely offline and collects no user data.
```

### What to Test（ビルドごと / 4000 字まで）

```
場所: TestFlight タブ → ビルド 0.10.0 (3) → 「テスト内容」
```

```
0.9.1 からの主な変更点です。

■ 自施設のプロトコルを登録できるようにしました
施設ごとの線量分割をプリセットとして保存し、計算・予定・合算の各タブで選べます。
α/β は空欄にでき、その場合は選んでも α/β を変更しません。書き出しと読み込みにも
対応しました（ネットワークは介しません）。

■ 品質タブの逸脱判定に、自施設独自の基準を登録できるようにしました
R100% / R50% / D2cm に、基準内・許容の 2 段階で閾値を設定できます。公表プロトコルの
表に載っていない体積や、検討されていない線量分割でも判定できます。
自施設の基準を選んでいる間は段階名が「基準内 / 基準をやや超える / 基準を超える」に
変わり、「公表されたプロトコルへの適合を示すものではありません」と常時表示します。

■ 頭部定位照射（SRS/SRT）の逸脱判定を追加しました
RTOG radiosurgery QA guidelines（Shaw 1993）の基準で、均一性指数と適合性指数を
判定します。適合性指数は両側判定で、適合しすぎ（処方等線量体積が標的より小さい）も
逸脱として扱います。原典は 3 基準を定めますが本アプリは 2 つしか判定しないため、
その旨を判定パネルに常時表示しています。

■ 出典と根拠の表示を全面的に見直しました
逸脱判定の根拠となる試験を出典として登録し、PMID つきで出典一覧から確認できる
ようにしました。線量分割プリセットの採用基準を JASTRO 放射線治療計画ガイドライン 2020 に
明記されているものへ改め、全件を照合しました。

■ 不具合の修正
保存データが読めない場合にそれを「未登録」と解釈して上書きし、登録を失う経路が
ありました。読み込みに失敗している間は保存せず、失敗を画面に出すようにしました。
そのほか、予定タブの見出しに文字列の内部表現が出ていた件などを直しています。

――――――

とくに見ていただきたい点

1. 判定の根拠が画面から確認できるか
   「Per protocol」などの判定が出たとき、それが何の基準によるもので、どこまでが
   原典に書いてあるのかが画面から辿れるかどうか。

2. 表示と計算が食い違っていないか
   許容値の表示と実際の判定が一致しているか。境界ちょうどの値で確かめていただけると
   助かります。

3. 自施設の基準と公表プロトコルの区別がついているか
   自施設の基準を選んでいるときに、公表プロトコルへの適合と誤解しうる表示が
   ないかどうか。
```

---

## 第 2 段階: 正式版（App Store 審査）

**未着手。** 必要なものは次のとおり。

### 揃っているもの

```
App アイコン           実装済み
プライバシーポリシー URL  https://yhi264.github.io/pocketrt/privacy/
審査ノート英文          上記と同じものを使える
```

### 未確定のもの

```
App 名                  ★
サブタイトル（30 字）     ★
プロモーションテキスト（170 字）  ★
説明（4000 字）           ★
キーワード（100 字）       ★
サポート URL             ★
カテゴリ（第 1 / 第 2）    ★
著作権表記               ★
価格                    ★
このバージョンの新機能      ★
スクリーンショット         ★ 撮り直しが必要（下記）
```

### スクリーンショットについて

現在 `app/screenshots/` にある 7 枚（1206 × 2622）は**品質タブを 1 枚も含まない**。

```
00-disclaimer-launch   免責同意
01-simple-calc         計算タブ
02-multi-course        合算タブ
03-oar-conversion      換算タブ
04-schedule            予定タブ
05-schedule-progress   予定タブ（進捗）
07-appicon-home        ホーム画面
```

D2（自施設の判定基準）と D4（頭部定位照射）で品質タブが大きく変わったため、
**主要機能が写っていない状態**である。G3（9/5）の判定基準に「スクリーンショット
取得済み」が入っており、そこで対応する想定。

---

## 注意

- **App Store Connect への入力は利用者本人が行う。** 資格情報を扱う操作は代行しない
- ★ の項目は本人しか決められない、または本人の連絡先が必要
