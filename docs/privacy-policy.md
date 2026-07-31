# PocketRT プライバシーポリシー

> 公開 URL: https://yhi264.github.io/pocketrt/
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

## 公開リポジトリの運用メモ

### 公開する範囲（2026-07-31 決定）

再現性の確認に必要な最小限とする。

**公開:**

| 対象 | 理由 |
|---|---|
| `PocketRT/` | ビルドに必要 |
| `PocketRTTests/` | 計算の妥当性が文献値と照合済みであることを示す唯一の手段。論文の test-first discipline の主張を支える |
| `project.yml` | ビルドに必要 |
| `README.md` | 免責・目的・ビルド手順・無関係性の明示 |
| `LICENSE` | MIT |
| `docs/index.html` | プライバシーポリシー（App Store Connect が要求） |

**非公開:**

| 対象 | 理由 |
|---|---|
| `academic/` | **未発表の論文原稿・抄録。公開すると prior publication の議論を招く** |
| `app/docs/superpowers/` | spec / plan。開発戦略と学会・論文の段取りを含む。必要なら投稿時に supplementary として個別提出 |
| `app/dev-log.md` | 開発工数・コスト・所見。論文本文の内容と重複 |
| `app/screenshots/` | 論文・ポスターの図として使用 |
| `playbooks/`, `STATUS.md`, `ROADMAP.md` | 内部の運用手順・計画 |

### 公開の手順（ソース追加時）

既存リポジトリを push すると `academic/` が履歴に載るため、**絶対に行わない**。
公開用リポジトリへは、対象ファイルのみをコピーして commit する。

```bash
# 公開リポジトリを clone した先で
cp -R <rtcalc-ios>/app/PocketRT       ./PocketRT
cp -R <rtcalc-ios>/app/PocketRTTests  ./PocketRTTests
cp    <rtcalc-ios>/app/project.yml    ./project.yml
# docs/superpowers が混入していないことを確認してから commit
find . -path ./.git -prune -o -name "superpowers" -print
```

### GitHub アカウント

`yhi264` で運用する（`shelfsmith` ではない）。push 前に必ず確認する。

```bash
gh api user --jq .login   # yhi264 であること
gh auth switch --user yhi264
```

`GITHUB_TOKEN` / `GH_TOKEN` が設定されていると switch が無効化されるため、その場合は `unset` してから切り替える。
