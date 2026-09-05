# PocketRT プライバシーポリシー

> 公開 URL: https://yhi264.github.io/pocketrt/privacy/
> （2026-08-17 に移設。ルートは紹介ページ用に空けた）
> 公開リポジトリ: https://github.com/yhi264/pocketrt （public / MIT）
> 最終更新日: 2026-07-31

このファイルは原本の記録である。実際に配信されているのは公開リポジトリの `docs/index.html`。
内容を変更する場合は両方を更新すること。

---

## 収集する情報

PocketRT は、利用者の個人情報を一切収集しません。

本アプリに入力された線量、分割回数、治療開始日などの情報は、すべて利用者の端末内でのみ処理されます。開発者を含むいかなる第三者にも送信されることはありません。

## ネットワーク通信

本アプリはネットワーク通信を行いません。すべての計算は端末内で完結します。

## 第三者への提供

収集する情報が存在しないため、第三者への提供は行いません。解析ツール、広告 SDK、クラッシュレポート収集ツールのいずれも組み込んでいません。

## 本アプリの位置づけ

PocketRT は、放射線治療に従事する医療従事者向けの教育および参考用ツールです。診断または治療の判断を行うものではありません。

臨床上の判断は、各施設のプロトコルおよび担当医の責任において行われる必要があります。

## お問い合わせ

本ポリシーに関するお問い合わせは、App Store Connect に登録された開発者連絡先までお願いします。

---

## English (published wording)

> 公開ページ（`https://yhi264.github.io/pocketrt/privacy/?lang=en`）に載っている
> 英文をここに写す。**アプリ内の英語（`Localizable.xcstrings` の en）もこの文言に
> 揃えてある**（2026-09-05）。同じ文書がアプリと Web で別の英語になっていると、
> どちらが本文なのか決められなくなる。文言を変えるときは 3 か所すべてを直すこと。

### Information collected

PocketRT collects no personal information of any kind.

Doses, numbers of fractions, treatment start dates and any other values entered into the app are processed solely on the user's own device. They are never transmitted to any third party, the developer included.

### Network communication

The app performs no network communication. Every calculation is completed on the device.

### Disclosure to third parties

Since no information is collected, none is disclosed to third parties. The app embeds no analytics tools, no advertising SDKs and no crash reporting tools.

### What this app is

PocketRT is an educational and reference tool for healthcare professionals working in radiation therapy. It does not make diagnostic or treatment decisions.

Clinical decisions must be made in accordance with each institution's protocols and under the responsibility of the attending physician.

### Contact

For inquiries about this policy, please use the developer contact details registered with App Store Connect.

---

## 公開リポジトリの運用メモ

### 公開する範囲（2026-07-31 決定）

再現性の確認に必要な最小限とする。

**公開:**

**このリポジトリから同期するもの**（`app/tools/sync-public.sh` の対象）

| 対象 | 理由 |
|---|---|
| `PocketRT/` | ビルドに必要 |
| `PocketRTTests/` | 計算の妥当性が文献値と照合済みであることを示す唯一の手段。論文の test-first discipline の主張を支える |
| `PocketRTUITests/` | `project.yml` がターゲットとして参照しているため、無いと xcodegen が失敗する。中身はスクリーンショット撮影の手順で、機微は無い |
| `project.yml` | ビルドに必要。`DEVELOPMENT_TEAM` は空にする |
| `CHANGELOG.md` | 何がいつ入ったかの記録。公開版の版番号と対応が取れる必要がある |
| `docs/data-sources.md` | 収録した線量分割と判定表の出典の台帳。再現性の主張を支える |
| `tools/sync-strings.sh` | 公開リポジトリの CI が実行する |

**公開リポジトリ側にしか無いもの**（同期で上書きしてはならない）

| 対象 | 備考 |
|---|---|
| `README.md` | 免責・目的・ビルド手順・無関係性の明示。あちらが正本 |
| `LICENSE` | MIT |
| `docs/index.html`・`docs/privacy/` | 紹介ページとプライバシーポリシー。あちらが正本 |
| `tools/make-icon.swift` | 公開側にのみ置いてある |
| `.github/workflows/ci.yml` | 公開版が単体でビルド・テストできることの検証 |

**非公開:**

| 対象 | 理由 |
|---|---|
| `academic/` | **未発表の論文原稿・抄録。公開すると prior publication の議論を招く** |
| `app/docs/superpowers/` | spec / plan。開発戦略と学会・論文の段取りを含む。必要なら投稿時に supplementary として個別提出 |
| `app/dev-log.md` | 開発工数・コスト・所見。論文本文の内容と重複 |
| `app/screenshots/` | 論文・ポスターの図として使用 |
| `playbooks/`, `STATUS.md`, `ROADMAP.md` | 内部の運用手順・計画 |

### 公開の手順（ソース更新時）

既存リポジトリを push すると `academic/` が履歴に載るため、**絶対に行わない**。
公開用リポジトリへは、対象ファイルのみをコピーして commit する。

**この工程は `app/tools/sync-public.sh` に落としてある。手でやらない。**

```bash
cd app
./tools/sync-public.sh --check <公開リポジトリのパス>   # ずれているかを見る
./tools/sync-public.sh         <公開リポジトリのパス>   # 同期して検証する
```

スクリプトが行うこと。コピー、`DEVELOPMENT_TEAM` の空文字化、Team ID と
認証情報の混入チェック、非公開資料への言及が増えていないかの確認、
`project.yml` と `CHANGELOG.md` の版番号の整合、公開版単体でのビルドとテスト。
**commit も push もしない。**内容を見てから人が commit する。

#### なぜ自動化したか（2026-09-06）

手順が手作業だったため、実際にずれた。この日の時点で公開側は 0.10.0
(build 3) / テスト 386 件、ローカルは 1.1.0 (build 11) / 417 件で、
**App Store で公開中の 1.0.0 すら公開リポジトリに載っていなかった。**
直近の commit は紹介ページ（`docs/`）ばかりで、リポジトリが更新されている
ように見えていたことが発覚を遅らせた。

論文は公開リポジトリの `PocketRTTests/` を test-first discipline の根拠として
引く。引き先が公開中のアプリより古いままでは主張が成り立たない。ずれを
`--check` で検出できるようにし、リリース前に必ず実行する。

公開側の CI にも版番号の整合検査を入れてある。非公開リポジトリは CI からは
見えないので「本当に最新か」は判定できないが、雑な同期はここで落ちる。

### Team ID の扱い（2026-08-01 決定）

**公開版の `project.yml` では `DEVELOPMENT_TEAM` を空文字列にする。**

ローカルの `project.yml` は署名に必要なため Team ID (``) を保持するが、
公開時は毎回これを空に書き換えること。理由は 2 点。

1. 他者がクローンしてビルドする際、どのみち自分の Team ID に差し替える必要がある。
   空の方が「ここを設定する」と分かりやすい
2. Team ID 自体は秘密情報ではない（配布バイナリから読み取れる公開識別子）が、
   不要な情報を公開リポジトリに置く必要はない

`DEVELOPMENT_TEAM: ""` でもシミュレータでのビルドとテストは通る
（`CODE_SIGNING_ALLOWED=NO` を指定する）。検証済み。

初回公開（2026-08-01）では Team ID を含めたまま push してしまい、
コミットを amend して force push で除去した。同じ手戻りを繰り返さないこと。

### GitHub アカウント

`yhi264` で運用する（`shelfsmith` ではない）。push 前に必ず確認する。

```bash
gh api user --jq .login   # yhi264 であること
gh auth switch --user yhi264
```

`GITHUB_TOKEN` / `GH_TOKEN` が設定されていると switch が無効化されるため、その場合は `unset` してから切り替える。
