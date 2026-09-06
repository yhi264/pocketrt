# 1.1.0（build 11）App Store Connect 貼り付け用シート

> **この文書は貼り付けの原本である。**`store-submission.md` は経緯と根拠を書く
> 文書で、そこの草案は読みやすさのために折り返してある。**折り返しをそのまま
> 貼ると、iPhone の幅で不自然な位置に改行が残る。**この文書は折り返しを畳んで
> あるので、コードブロックの中身をそのままコピーして貼ること。
>
> 改行が残っているのは意味のある改行だけである（■ の見出し行の後、段落の間）。
> **貼るときに改行を足さない。**
>
> 作成 2026-09-06。対象ビルドは TestFlight の build 11。
> 提出前に `./tools/check-release-ready.sh <公開リポジトリのパス>` を通すこと。

---

## 日本語ロケール

### App 名（8 字 / 30）

```
PocketRT
```

### サブタイトル（18 字 / 30）

```
放射線治療の BED・EQD2 計算
```

### プロモーションテキスト（126 字 / 170）

```
線量分割の生物学的等価線量（BED・EQD2）、複数コースの合算、治療日程、プラン品質指標の逸脱判定を 1 つにまとめた、放射線治療の専門家向けの計算ツールです。通信は一切行わず、すべて端末内で完結します。内蔵する線量分割はすべて出典を明示しています。
```

### 説明（1082 字 / 4000）

```
PocketRT は、放射線治療に従事する医師・医学物理士・診療放射線技師のための計算ツールです。日常の治療計画で繰り返し行う計算を、出典を確かめられる形で 1 つのアプリにまとめています。

■ 生物学的等価線量の計算
線量と分割回数から BED と EQD2 を求めます。α/β 比は組織ごとに変更できます。

■ 分割変更の換算
分割回数または 1 回線量を指定して、別の線量分割に置き換えたときの線量を求めます。

■ 複数コースの合算
複数のコースの BED と EQD2 を合算します。評価する組織の α/β を 1 つ選び、すべてのコースをその α/β で評価します。単純加算であり回復係数を考慮しないため、再照射計画には用いないでください。

■ 治療日程
開始日と分割回数から終了予定日を求めます。日本の祝日、週末、個別の休止日を反映したカレンダーを表示します。

■ プラン品質指標の逸脱判定
肺 SBRT では R100%、R50%、D2cm を PTV 体積に応じて判定します。頭部定位照射（SRS/SRT）では Homogeneity index と Conformity index を判定します。自施設で用いている基準を登録して判定することもできます。

■ 線量分割プリセット
JASTRO 放射線治療計画ガイドライン 2024 に記載のある線量分割を収録しています。自施設のプロトコルを登録して、計算・予定・合算の各画面で呼び出せます。

■ 出典の明示
アプリが用いるすべての数値について、出典を一覧で確認できます。各項目には一次文献かガイドラインかの区別を付けています。判定の根拠が公表プロトコルに無い場合は、その旨を判定画面に常時表示します。

■ 通信を行いません
入力した内容も計算結果も、端末の外に出ることはありません。アカウント登録は不要で、利用者を識別する情報を一切収集しません。

―――――――――――――――――――

【ご利用にあたって】

本アプリは放射線治療の専門知識を持つ医療従事者を対象とした計算補助ツールです。医療機器ではなく、診断や治療方針の決定を行うものではありません。

計算結果および判定は、必ず利用者ご自身の専門的判断により検証してください。本アプリの出力をそのまま臨床判断の根拠とすることは意図していません。

線形二次モデル（LQ モデル）には適用範囲があり、特に 1 回線量の大きい照射では実際の生物効果と乖離しうることが知られています。モデルの前提を理解したうえでご利用ください。
```

### キーワード（65 字 / 100）

```
BED,EQD2,放射線治療,線量,分割,SBRT,SRS,IMRT,寡分割,生物学的等価線量,治療計画,医学物理,腫瘍,放射線科
```

### このバージョンの新機能（494 字 / 4000）

```
■ 英語に対応しました

端末の言語が英語の場合、画面の表示が英語になります。日本語の表示は変わりません。

出典一覧では、日本語のガイドラインからの引用句は原文のまま残し、英語の説明と訳を添えています。公式の英訳が無いガイドラインの引用を英訳に差し替えると、原典に無い文字列を引用として示すことになるためです。

■ 脳転移 SRS 単発・標準（20 Gy/1 回）の出典を修正しました

従来 RTOG 90-05 を出典としていましたが、同試験の線量段階（最大径ごとの開始線量 18 / 15 / 12 Gy から 3 Gy 刻みで増量）に 20 Gy は存在しません。20 Gy/1 回の前向き研究上の根拠は JLGK0901（腫瘍体積 4〜10 mL の辺縁線量 20 Gy）にあるため、出典を付け替えました。

あわせて、脳転移 SRS 単発の 2 件に適用条件の注記を加えました。20 Gy は腫瘍体積 4〜10 mL（4 mL 未満は 22 Gy）、24 Gy は最大径 20 mm 以下かつ再発・既照射例が対象です。線量だけを示すと、条件の付かない推奨線量に読めるためです。
```

### サポート URL

```
https://yhi264.github.io/pocketrt/
```

### 著作権表記

```
2026 Yoshiki Hiraki
```

## English (U.S.) ロケール

### Name（8 字 / 30）

```
PocketRT
```

### Subtitle（27 字 / 30）

```
BED & EQD2 for radiotherapy
```

### Promotional Text（167 字 / 170）

```
BED/EQD2, multi-course sums, treatment schedules and plan-quality deviation checks in one app for radiation oncology. No network access. Every preset cites its source.
```

### Description（2589 字 / 4000）

```
PocketRT is a calculator for the physicians, medical physicists and radiation therapists who work in radiation oncology. It brings the calculations you repeat every day in treatment planning into one app, in a form where you can check the source of every number.

■ Biologically effective dose
Computes BED and EQD2 from the dose and the number of fractions. The α/β ratio can be changed per tissue.

■ Fractionation conversion
Specify either the number of fractions or the dose per fraction, and the app derives the dose for the alternative schedule.

■ Multi-course summation
Sums BED and EQD2 across several courses. You choose one α/β for the tissue being evaluated, and every course is evaluated with it. This is a simple sum with no recovery factor, so it must not be used for re-irradiation planning.

■ Treatment schedule
Derives the expected end date from the start date and the number of fractions, and shows a calendar that accounts for Japanese public holidays, weekends and individual break days.

■ Plan-quality deviation assessment
For lung SBRT, assesses R100%, R50% and D2cm against PTV volume. For intracranial stereotactic irradiation (SRS/SRT), assesses the homogeneity index and the conformity index. You can also register and use your own institutional criteria.

■ Fractionation presets
Includes the fractionation schedules stated in the JASTRO Radiotherapy Planning Guidelines 2024. Your own institutional protocols can be registered and recalled from the calculation, schedule and summation screens.

■ Sources are stated
Every number the app uses can be traced from a single list, with each entry marked as either a primary publication or a guideline. When the basis of an assessment is not in a published protocol, the assessment screen says so at all times.

■ No network access
Neither what you enter nor what the app computes ever leaves the device. No account is required, and no information identifying the user is collected.

―――――――――――――――――――

[Before you use this app]

This app is a calculation aid for healthcare professionals with specialist knowledge of radiation oncology. It is not a medical device, and it does not make diagnoses or determine treatment.

Every result and every assessment must be verified by your own professional judgment. The output of this app is not intended to serve, on its own, as the basis of a clinical decision.

The linear-quadratic model has a range of validity, and it is known to diverge from the observed biological effect particularly at large doses per fraction. Please use the app with its assumptions in mind.
```

### Keywords（94 字 / 100）

```
BED,EQD2,radiotherapy,radiation,oncology,dose,fractionation,SBRT,SRS,IMRT,hypofraction,physics
```

### What's New（423 字 / 4000）

```
PocketRT is now available in English. The interface, the source list and the disclaimers are all localized. Quotations from Japanese guidelines are kept in the original Japanese with an English rendering alongside, so that what the guideline actually says can still be checked.

Fixed: the source for single-fraction SRS 20 Gy for brain metastasis was RTOG 90-05, which never used a 20 Gy dose level. It now cites JLGK0901.
```

## App 審査に関する情報 — メモ（Notes）

1.0.0 のメモをそのまま使い、末尾に 1.1.0 の段落を足す。全文を下に置く。

```
PocketRT is a reference calculator for RADIATION dose in radiation oncology (biologically effective dose, BED, and equivalent dose in 2 Gy fractions, EQD2). It is NOT a drug dosage calculator — it does not compute or recommend any medication dose, and it does not interact with any drug database.

Intended users are radiation oncology professionals (radiation oncologists and medical physicists), not patients. The app is not a medical device and does not diagnose, treat, or make treatment decisions.

METHODOLOGY AND SOURCES Every formula used (linear-quadratic model) is shown in the app's Information screen. The reference list cites the primary literature with PubMed IDs, and distinguishes three source levels: primary literature, guideline, and unidentified. No entry is currently in the third category.

PLAN QUALITY EVALUATION The app compares user-entered dosimetric indices against published protocol tables (RTOG 0813 / 0915 for lung SBRT; RTOG radiosurgery QA guidelines, Shaw 1993, for cranial SRS/SRT). These are citations of published tables, not recommendations by the app. The source of every judgement is displayed together with the judgement itself, and limitations are stated on screen — for example, that the cranial criteria define three measures while the app evaluates only two, and that the referenced document predates IMRT/VMAT.

Users may also register their own institutional thresholds. When such a user-defined criterion is selected, the app changes the wording away from the protocol terms ("Per protocol" / "Minor deviation") and permanently displays a notice stating that the judgement is based on criteria entered by the user and does not indicate conformance to any published protocol.

DISCLAIMER A disclaimer is presented on first launch and requires explicit consent. It states that the app is for educational and reference purposes, that results do not constitute clinical decisions, and that treatment decisions must be made using institutional protocols, current guidelines (JASTRO / NCCN / ESTRO), and the judgment of the attending physician and medical physicist. The disclaimer remains readable from the Information screen after consent.

PRIVACY The app works entirely offline. It contains no networking code, no third-party SDKs, and no analytics. No account is required and no user data is collected. Reference links to PubMed / DOI open in the user's own browser.

WHAT CHANGED IN THIS VERSION (1.1.0)

1. English localization. The entire interface is now available in English. No calculation, threshold, or source was changed by this work.

Quotations from Japanese guidelines (JASTRO Radiotherapy Planning Guidelines 2024) are kept in the original Japanese with an English rendering alongside, because no official English edition exists and replacing the quotation with a translation would present a string that does not appear in the source.

2. Citation correction. The source for single-fraction stereotactic radiosurgery at 20 Gy for brain metastasis was RTOG 90-05. That trial escalated in 3 Gy steps from starting doses of 18 / 15 / 12 Gy by tumour diameter and never used a 20 Gy level, so it cannot be the source for that dose. The preset now cites JLGK0901, which prescribed 20 Gy to the lesion periphery for tumour volumes of 4-10 mL. Conditions of applicability are now shown with both single-fraction presets.

As in previous versions, every dose in this app is a RADIATION dose in radiation oncology. No medication is involved anywhere in the app.
```

## スクリーンショット

```
日本語   app/screenshots/     01〜09 を提出（10 は予備）。1.0.0 のものを流用する
英語     app/screenshots-en/  01〜09 を提出（10 は予備）
```

日本語版を撮り直す必要はない。日本語の表示は 1.1.0 で変わっていない。
20 Gy の注記が増えたのはプリセット選択シートだが、提出する 01〜09 に
その画面は含まれない。

## そのほかの欄

```
プライバシーポリシー URL   https://yhi264.github.io/pocketrt/privacy/
輸出コンプライアンス       暗号化を使用していない
年齢制限                   1.0.0 から変更なし
App のプライバシー          1.0.0 から変更なし（データを収集していません）
ビルド                     TestFlight の build 11
```

## 注意

**日本語の説明欄は、公開中の文面ではなく上記で置き換えること。** 公開中のものは
草案より古く、「■ 複数コースの合算」がこの機能を再照射で使うものとして案内して
いる。アプリは同じ機能に「再照射計画には用いないでください」を常時表示しており、
正面から食い違っている。説明文は版の提出時にしか変えられない。

**1.4.2 を再度指摘された場合**は `docs/appeal-1.4.2.md` の返信文を使う。
1.0.0 のときはそれで通っている。

