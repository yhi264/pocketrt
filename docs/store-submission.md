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
ようにしました。線量分割プリセットの採用基準を JASTRO 放射線治療計画ガイドライン 2024 に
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

### What to Test — ビルド 1.0.0 (10)

```
場所: TestFlight タブ → ビルド 1.0.0 (10) → 「テスト内容」
```

```
build 5 からの変更点です。このビルドから版数を 1.0.0 としました。

■ 合算タブの α/β を、コースごとではなく画面に 1 つにしました
これまではコースごとに α/β を入力できましたが、画面上部の「評価する組織」に
1 つだけ置く形に変えました。すべてのコースがその α/β で評価されます。

BED は組織ごとの量で、α/β を選ぶことが「どの組織の生物効果を見ているか」を
決めています。コースごとに別の α/β を入れると、腫瘍の BED と晩期反応組織の
BED を足すことになり、その和が生物効果を表す組織は存在しません。合算が意味を
持つのは評価対象の組織を 1 つ決めたときだけなので、そう作り直しました。

**あわせて、プリセットをコースに当てても α/β が変わらなくなりました。**
プリセットが持つ α/β はその部位の代表値であって、いま評価している組織とは
別物です。コースへの操作で他のコースの評価基準まで変わるのを避けています。
α/β は上の欄で選んでください（α/β プリセットもそこにあります）。

■ 自施設の判定基準を書き出し・読み込みできるようにしました
品質タブの「自施設の基準を管理」から、登録した基準をファイルに書き出し、
読み込めるようになりました。ネットワークは介しません。読み込みは既存を消さず、
同じ基準は上書き、それ以外は追加します。取り込む前に件数と扱いを確認する画面が出ます。

保存データが壊れて読めなくなったときの復旧手段としても使えます。これまでは破棄して
作り直すしかありませんでしたが、書き出しておいたファイルがあれば取り戻せます。

一方、端末のロックや一時的な障害で保存データを「開けないだけ」のときと、保存データが
新しい形式で読めないときには、読み込みの導線を出していません。どちらもデータ自体は
無事で、アプリを再起動するか更新すれば読めます。ここで読み込んで置き換えると、
無事なデータを失うことになるためです。

■ 数値キーパッドを閉じられなかった不具合を修正しました
数値の入力欄を一度タップすると、キーボードを閉じる手段がありませんでした。
キーボードがタブバーを覆うため、タブの切り替えもできなくなっていました。
キーボード上に「完了」を出し、画面をスクロールしても閉じるようにしました。
入力欄のある 5 画面（計算・合算・換算・予定・品質）すべてが対象です。

■ 入力欄の並びを整えました
ラベルの長さがそのまま入力欄の開始位置になっていたため、欄ごとに左端がばらついて
いました。入力欄が 11 個ある品質タブでは、すべてが別の位置から始まっていました。
単位（cc / Gy / Fr）の文字幅の違いが右端のずれにもなっていました。ラベルを行の
左端、入力欄と単位を右端に置いて、両端とも揃えています。

入力欄の幅も見直しました。以前は画面幅いっぱいに広がっていましたが、ここに入るのは
2〜4 桁の数値なので、その桁数に合わせています。**幅が足りない場面があればお知らせ
ください。**実際に入力される値の桁を、こちらで見きれていません。

なお文字サイズをアクセシビリティ用の大きさにすると、ラベルが入力欄の上に積まれる
構成に切り替わります。横に並べたままでは行が画面幅を超えてラベルが切れるためです。

■ 参照している JASTRO ガイドラインを 2024 年版にしました
線量分割プリセットの採用基準としている「JASTRO 放射線治療計画ガイドライン」の
参照を、2020 年版から 2024 年版へ更新しました。出典一覧（情報画面 → 出典）に
表示される年号と引用文が変わります。**引用文が原典と一致しているかは、お手元に
2024 年版がある方に見ていただけると助かります。**

■ プリセットの書き出しが片道だった不具合を修正しました
自施設プリセットを書き出したファイルが、読み込みの一覧に現れませんでした。
書き出したファイルが JSON として扱われず、拡張子も付いていなかったためです。
書き出しと読み込みは対で意味を持つ機能なので、片道では使えません。

――――――

とくに見ていただきたい点

1. 合算タブの α/β が 1 つになったことに違和感がないか
   これまでコースごとに入れていた方には手順が変わります。プリセットを当てても
   α/β が変わらない点も含め、実際の使い方に照らして不都合がないかどうか。
   なお「コースごとに別の α/β で評価したい」という使い方があれば、それは
   合算ではなく別々に計算すべき場面かもしれません。そう感じた場面があれば
   教えてください。

2. 書き出したファイルを読み込めるか
   自施設の基準とプリセットの両方で、書き出す → ファイルに保存 → 読み込む、が
   通るかどうか。保存先（iCloud Drive / このiPhone内）による違いも見ていただけると
   助かります。

3. 読み込みの確認画面が、何が起きるかを言えているか
   他施設の方が書き出したファイルを読み込むと、それが自施設の基準として判定に
   使われます。取り込む前の確認画面が、そのことを十分に伝えているかどうか。
   判定は「基準内」「基準を超える」という臨床的な言明を生むため、ここは
   厳しめに見ていただきたいところです。
```

**書き方の方針**（次のビルドでも踏襲する）

- **不具合の修正は、それが自分の作ったものであることを隠さない。** テスターは
  前のビルドで困った経験を持っているかもしれず、直ったことが伝わらないと同じ
  報告をもう一度させることになる
- **見てほしい点は 3 つまで。** 多いと全部が流し読みになる。入力欄の幅のように、
  調べてもらうのではなく気づいたら教えてほしいだけのことは、本文の中で頼む
- **こちらが自信のない箇所を名指しする。** 外付けキーボード、保存先の違い、
  入力欄の幅は、いずれも手元で確かめきれていない

---

## 第 2 段階: 正式版（App Store 審査）

**未着手。** 必要なものは次のとおり。

### 揃っているもの

```
App アイコン           実装済み
プライバシーポリシー URL  https://yhi264.github.io/pocketrt/privacy/
審査ノート英文          上記と同じものを使える
```

### 記入内容（草案）

**掲載情報は全項目そろっている**（2026-08-19）。そのまま貼れる。
App Store Connect への入力は本人が行う。

なお第 1 段階（外部 TestFlight）のベータ版 App 審査情報だけは、
本人の連絡先が要る（§ 上記の ★記入）。

#### App 名（30 字）

```
PocketRT
```

名前に説明を足す書き方（「PocketRT — 放射線治療計算」等）もできるが、勧めない。
検索に効くのはキーワード欄とサブタイトルで、名前を長くしても順位は上がらない。
短い名前はホーム画面でも省略されず、学会で口頭で伝えるときにも通る。

#### サブタイトル（30 字）

```
放射線治療の BED・EQD2 計算
```

18 字。名前の直下に出る唯一の説明で、検索対象でもある。専門家が実際に打つ語
（BED, EQD2）を入れてある。

#### プロモーションテキスト（170 字・任意）

**空欄でも提出できる。**ただし説明文の上に出る位置なので埋める。

**改行を入れないこと。** 下記は 1 段落で入力する。文書上の折り返しをそのまま
入れると、iPhone の幅で不自然な位置に改行が残る。

常設案（126 字）。版に紐づかず残り続けるので、特定のバージョンの新機能には
触れない。英語対応は「このバージョンの新機能」で伝わるし、この欄を読むのは
日本語環境の利用者である。

```
線量分割の生物学的等価線量（BED・EQD2）、複数コースの合算、治療日程、プラン品質指標の逸脱判定を 1 つにまとめた、放射線治療の専門家向けの計算ツールです。通信は一切行わず、すべて端末内で完結します。内蔵する線量分割はすべて出典を明示しています。
```

**この欄だけは審査を通さずいつでも差し替えられる。**学会の直前に下記へ
差し替え、会期が終わったら常設案に戻す運用ができる（136 字）。

```
第62回日本医学放射線学会秋季臨床大会（2026年9月11〜13日・旭川）で発表します。BED・EQD2、複数コースの合算、治療日程、プラン品質指標の逸脱判定を 1 つにまとめた放射線治療の専門家向けツールです。通信は行わず、内蔵する線量分割はすべて出典を明示しています。
```

学会の情報（2026-09-06 に公式サイトで確認）:

```
名称    第62回日本医学放射線学会秋季臨床大会
会期    2026 年 9 月 11 日（金）〜13 日（日）
会場    旭川市民文化会館 / OMO7 旭川（旭川市）
会長    沖崎 貴琢（旭川医科大学 放射線医学講座 教授）
URL     https://www.congre.co.jp/jrs62/index.html
```

**1.0.0 では入力済みで、いまも公開ページに出ている**（2026-09-06 に
`https://apps.apple.com/jp/app/id6796613655` で確認。説明欄の第 1 段落がこれ）。
実際に入っているのは改行を外した 1 段落の形である。1.1.0 の編集画面で空に
見えるのは、この欄が版ごとに持たれるためで、公開中の内容が消えたわけではない。

#### 説明（4000 字）

```
PocketRT は、放射線治療に従事する医師・医学物理士・診療放射線技師のための
計算ツールです。日常の治療計画で繰り返し行う計算を、出典を確かめられる形で
1 つのアプリにまとめています。

■ 生物学的等価線量の計算
線量と分割回数から BED と EQD2 を求めます。α/β 比は組織ごとに変更できます。

■ 分割変更の換算
分割回数または 1 回線量を指定して、別の線量分割に置き換えたときの線量を求めます。

■ 複数コースの合算
複数のコースの BED と EQD2 を合算します。評価する組織の α/β を 1 つ選び、すべてのコースをその α/β で評価します。単純加算であり回復係数を考慮しないため、再照射計画には用いないでください。

■ 治療日程
開始日と分割回数から終了予定日を求めます。日本の祝日、週末、個別の休止日を
反映したカレンダーを表示します。

■ プラン品質指標の逸脱判定
肺 SBRT では R100%、R50%、D2cm を PTV 体積に応じて判定します。頭部定位照射
（SRS/SRT）では Homogeneity index と Conformity index を判定します。
自施設で用いている基準を登録して判定することもできます。

■ 線量分割プリセット
JASTRO 放射線治療計画ガイドライン 2024 に記載のある線量分割を収録しています。
自施設のプロトコルを登録して、計算・予定・合算の各画面で呼び出せます。

■ 出典の明示
アプリが用いるすべての数値について、出典を一覧で確認できます。各項目には
一次文献かガイドラインかの区別を付けています。判定の根拠が公表プロトコルに
無い場合は、その旨を判定画面に常時表示します。

■ 通信を行いません
入力した内容も計算結果も、端末の外に出ることはありません。アカウント登録は
不要で、利用者を識別する情報を一切収集しません。

―――――――――――――――――――

【ご利用にあたって】

本アプリは放射線治療の専門知識を持つ医療従事者を対象とした計算補助ツールです。
医療機器ではなく、診断や治療方針の決定を行うものではありません。

計算結果および判定は、必ず利用者ご自身の専門的判断により検証してください。
本アプリの出力をそのまま臨床判断の根拠とすることは意図していません。

線形二次モデル（LQ モデル）には適用範囲があり、特に 1 回線量の大きい照射では
実際の生物効果と乖離しうることが知られています。モデルの前提を理解したうえで
ご利用ください。
```

医療系アプリの審査では、**何をするものでないかを明示してあるか**が見られる。
末尾の「ご利用にあたって」は削らないほうがいい。医療機器ではないこと、
判定を利用者が検証する前提であることを書いてある。

#### ⚠ 公開中の説明文が、この文書の草案より古い（2026-09-06 発見）

公開ページと上記の草案を照合したところ、**2 箇所が違っていた。**公開されて
いるのは古い文面である。1.1.0 の提出時に上記の草案で置き換えること。

```
■ 複数コースの合算
  公開中: 再照射や多部位への照射で、複数のコースを臓器ごとに合算します。
  草案  : 複数のコースの BED と EQD2 を合算します。評価する組織の α/β を
          1 つ選び、すべてのコースをその α/β で評価します。単純加算であり
          回復係数を考慮しないため、再照射計画には用いないでください。

■ 分割変更の換算
  公開中: ある線量分割を別の分割回数に置き換えたときの線量を求めます。
  草案  : 分割回数または 1 回線量を指定して、別の線量分割に置き換えたときの
          線量を求めます。
```

**複数コースの合算の食い違いは、単なる古さの問題ではない。**公開中の文面は
この機能を「再照射で使うもの」として案内しているが、**アプリ自身は再照射に
使わないよう警告している**（合算タブに常時表示。「⚠ 再照射では回復係数
(recovery factor)を考慮する必要があります。本計算は単純加算であり、再照射
計画には用いないでください。」）。ストアの説明とアプリの警告が正面から
食い違っている状態で公開されている。

分割変更の換算の方は、実装（分割回数と 1 回線量のどちらでも指定できる）を
公開中の文面が言い表せていないというだけで、危険は無い。

#### キーワード（100 字 / 半角カンマ区切り・スペースを入れない）

```
BED,EQD2,放射線治療,線量,分割,SBRT,SRS,IMRT,寡分割,生物学的等価線量,治療計画,医学物理,腫瘍,放射線科
```

名前とサブタイトルに入っている語は重複させなくてよい（Apple は両方を検索対象に
含める）。スペースを入れると 1 文字として数えられるので入れない。

#### サポート URL

```
https://yhi264.github.io/pocketrt/
```

先ほど案内ページにしたルート。**プライバシーポリシー URL とは別のものを入れる**
必要があり、ここがちょうど合う。

#### カテゴリ

```
第 1 カテゴリ   メディカル
第 2 カテゴリ   仕事効率化
```

「メディカル」は医療従事者向けツールの標準的な置き場所。第 2 を「参考書」に
する案もあるが、本アプリの主目的は計算であって閲覧ではない。

#### 著作権表記

```
2026 Yoshiki Hiraki
```

年は初版公開年。`©` は Apple が自動で付けるので書かない。

#### 価格

```
無料（App 内課金なし）
```

**決定済み（2026-08-19）。** 学会で配って使ってもらう段階であり、有料は試用の
障壁になる。

**寄付（ドネーションウェア）は後から足せる。** 足すときの注意が 1 つある——
開発者自身への寄付（いわゆる投げ銭）は **App 内課金（消耗型）で行う**。
外部の決済ページへ誘導する形は審査で止まる。一方、認定 NPO 等への寄付は
逆に App 内課金を使えない（Web か Apple Pay）。今回は前者にあたる。

App 内課金の追加はアプリ本体の再審査を伴わず、課金アイテム単体の審査で済む。
**先に無料で出しておいて損はない。** 逆に、一度無料で公開したものを有料に
変えると既存利用者の心証は悪いので、その方向は避ける。

#### このバージョンの新機能

```
初回リリースです。
```

初回は履歴が無いので、これで審査を通る。

### 英語ロケール（English (U.S.)）の記入内容

**1.1.0 で追加する。** App Store Connect では言語ごとに「ローカリゼーションを
追加」して、下記を入れる。日本語ロケールの記入内容は変更しない。

英語は **English (U.S.)** を選ぶ。綴りはアプリ内の文言と揃えて米国式にしてある
（tumor / esophageal / judgment）。引用している文献（IJROBP, JCO, NEJM）も
米国式で書かれており、ここだけ英国式にする理由がない。

#### App 名（30 字）

```
PocketRT
```

日本語ロケールと同じ。**ロケールごとに変えられるが、変えない。**学会や論文で
名前を口に出すのは同じ 1 つのアプリで、言語で別名になると検索も紹介も割れる。

#### サブタイトル（30 字）

```
BED & EQD2 for radiotherapy
```

27 字。日本語版（「放射線治療の BED・EQD2 計算」）と同じ役割を持たせてある。
検索対象なので、専門家が実際に打つ語（BED, EQD2）を先頭に置いた。

#### プロモーションテキスト（170 字）

```
BED/EQD2, multi-course sums, treatment schedules and plan-quality deviation checks in one app for radiation oncology. No network access. Every preset cites its source.
```

167 字。日本語版と同じく、審査を通さずいつでも差し替えられる欄。

#### 説明（4000 字）

```
PocketRT is a calculator for the physicians, medical physicists and radiation
therapists who work in radiation oncology. It brings the calculations you repeat
every day in treatment planning into one app, in a form where you can check the
source of every number.

■ Biologically effective dose
Computes BED and EQD2 from the dose and the number of fractions. The α/β ratio
can be changed per tissue.

■ Fractionation conversion
Specify either the number of fractions or the dose per fraction, and the app
derives the dose for the alternative schedule.

■ Multi-course summation
Sums BED and EQD2 across several courses. You choose one α/β for the tissue being
evaluated, and every course is evaluated with it. This is a simple sum with no
recovery factor, so it must not be used for re-irradiation planning.

■ Treatment schedule
Derives the expected end date from the start date and the number of fractions,
and shows a calendar that accounts for Japanese public holidays, weekends and
individual break days.

■ Plan-quality deviation assessment
For lung SBRT, assesses R100%, R50% and D2cm against PTV volume. For intracranial
stereotactic irradiation (SRS/SRT), assesses the homogeneity index and the
conformity index. You can also register and use your own institutional criteria.

■ Fractionation presets
Includes the fractionation schedules stated in the JASTRO Radiotherapy Planning
Guidelines 2024. Your own institutional protocols can be registered and recalled
from the calculation, schedule and summation screens.

■ Sources are stated
Every number the app uses can be traced from a single list, with each entry marked
as either a primary publication or a guideline. When the basis of an assessment is
not in a published protocol, the assessment screen says so at all times.

■ No network access
Neither what you enter nor what the app computes ever leaves the device. No account
is required, and no information identifying the user is collected.

―――――――――――――――――――

[Before you use this app]

This app is a calculation aid for healthcare professionals with specialist knowledge
of radiation oncology. It is not a medical device, and it does not make diagnoses or
determine treatment.

Every result and every assessment must be verified by your own professional judgment.
The output of this app is not intended to serve, on its own, as the basis of a
clinical decision.

The linear-quadratic model has a range of validity, and it is known to diverge from
the observed biological effect particularly at large doses per fraction. Please use
the app with its assumptions in mind.
```

日本語版と同じ構成にしてある。**末尾の [Before you use this app] は削らない。**
医療系アプリの審査では「何をするものでないか」が明示されているかを見られる。
医療機器ではないこと、判定を利用者が検証する前提であることを書いてある。

#### キーワード（100 字 / 半角カンマ区切り・スペースを入れない）

```
BED,EQD2,radiotherapy,radiation,oncology,dose,fractionation,SBRT,SRS,IMRT,hypofraction,physics
```

94 字。名前とサブタイトルに入っている語（PocketRT, BED, EQD2, radiotherapy）は
Apple が両方を検索対象に含めるので重複させなくてよいが、BED / EQD2 は打鍵される
語なので残した。

#### サポート URL / プライバシーポリシー URL / カテゴリ / 著作権表記 / 価格

日本語ロケールと同じものを使う。案内ページ（`https://yhi264.github.io/pocketrt/`）と
プライバシーポリシー（`https://yhi264.github.io/pocketrt/privacy/`）は
どちらも日英二言語で、`?lang=en` で英語の紙面をそのまま渡せる。

#### このバージョンの新機能

```
PocketRT is now available in English. The interface, the source list and the
disclaimers are all localized. Quotations from Japanese guidelines are kept in
the original Japanese with an English rendering alongside, so that what the
guideline actually says can still be checked.

Fixed: the source for single-fraction SRS 20 Gy for brain metastasis was RTOG
90-05, which never used a 20 Gy dose level. It now cites JLGK0901.
```

### スクリーンショット

**撮影済み・並び順確定（2026-08-19）。** `app/screenshots/` に 10 枚、いずれも
**1320 × 2868**（App Store Connect が必須とする 6.9 インチ）。

**ファイル名の番号が、そのまま App Store Connect に並べる順序。** 01 から順に
入れる。**09 まで（9 枚）を提出し、10 は予備。**

```
01-simple-calc            計算    BED 72.0 Gy10 / EQD2 60.0 Gy
02-multi-course           合算
03-conversion             換算
04-schedule               予定    終了予定日と治療期間
05-schedule-calendar      予定    治療日・週末・祝日を色と記号で描いたカレンダー
06-quality-lung-sbrt      品質    RTOG 0813 の逸脱判定（Minor deviation / Per protocol）
07-quality-cranial-srs    品質    頭部定位照射（MDPD / PITV、GI の但し書き）
08-quality-institutional  品質    自施設の基準（基準内 / 基準をやや超える）
09-disclaimer             免責

10-institutional-editor   予備    自施設の基準の管理画面。項目 2 件の一覧でほぼ余白に
                                  なるため提出しない。縮小表示で内容が読めない
```

**並びはアプリのタブ順に合わせてある**（計算 → 合算 → 換算 → 予定 → 品質 →
免責）。撮影順とは別で、撮影順は画面遷移の都合で決まる。ストアの並びが
アプリの並びと一致していれば、入れた人が画面を探さずに済む。

プレビューに出るのは先頭 1〜3 枚（01 計算 / 02 合算 / 03 換算）。**サブタイトル
「放射線治療の BED・EQD2 計算」と 1 枚目が一致する。**

#### 英語ロケールのスクリーンショット

**撮影済み（2026-09-05・1.1.0）。** `app/screenshots-en/` に 10 枚、
いずれも 1320 × 2868。**ファイル名も並び順も日本語版と同じ。**撮る画面を
言語で変えると、ストアの並びが言語で食い違い、入れる人が毎回対応を取り直す
ことになる。

自施設の基準（08 / 10 に写る）は英語の fixture
（`tools/screenshot-fixtures/custom-protocols-en.json`）を使う。利用者が
登録するデータなので翻訳の対象ではないが、英語の紙面に
「当院 肺SBRT 50Gy/5」が写っていると、アプリが日本語だけのものに見える。

#### 提出前のゲート（archive を上げる前に必ず実行）

```
cd app && ./tools/check-release-ready.sh <公開リポジトリのパス>
```

**通らなければ archive を上げてはならない。** 見るのは 4 点。

1. 版番号が 3 か所で整合している（`check-version.sh` を内側で実行）
2. `app/` に未コミットの変更が無い（出荷物がどのコミットか特定できること）
3. 公開リポジトリがローカルと同期され、push 済みである
4. **その公開コミットで CI が成功している**（走行中も落とす）

2026-09-06、CI が緑だと誤認したまま build 11 の archive を上げてしまった。
実際にはその時点で CI は落ちていた（英語ロケールで日本語の文言を検査していた
44 件。製品の欠陥ではなかったため実害は出なかった）。**原因は「CI の結果を
目で見て確認する」運用に頼っていたことである。**4 の検査は、走っている最中の
実行も「たぶん通る」で通さない。今回まさにその状態で提出している。

**build 番号は取り返しがつかない。**App Store Connect は同じ
`CFBundleVersion` を二度受け取らない。上げた時点でその番号は消費される。

提出したあとは、次のゲートを効かせるために 2 つやること（スクリプトが最後に
表示する）。CHANGELOG の「未リリース」を配布日つきの見出しに変えることと、
次の作業に入る前に `CURRENT_PROJECT_VERSION` を上げること。これをやらないと
`check-version.sh` が build 番号の使い回しを検出できない。

#### 版番号だけを確認する

```
cd app && ./tools/check-version.sh
```

`project.yml`（正本）・`project.pbxproj`（生成物）・`CHANGELOG.md`（記録）の
3 か所が同じ番号を指していること、build 番号が前回リリースより増えている
ことを確かめる。**手で直す場所が複数あるため、片方だけ上がった状態で提出物が
できる。** App Store Connect は同じ `CFBundleVersion` を二度受け取らないので、
build 番号のずれは提出の場で初めて露見することになる。

`xcodegen generate` をかけ忘れたまま commit すると `project.pbxproj` だけが
古い番号のまま残るが、これもここで落ちる。

#### 撮り直し方

```
cd app && ./tools/screenshots.sh            # 日本語 → screenshots/
cd app && LOCALE=en ./tools/screenshots.sh  # 英語   → screenshots-en/
```

画面遷移・入力値・ファイル名は `PocketRTUITests/ScreenshotTests.swift` に
固定してある。手で撮ると機種・OS・入力値・言語が撮影のたびに変わり、次の
リリースで 1 枚だけ撮り直したときに他と揃わなくなる。

要素の特定に使う文言は同ファイルの `Labels` に言語ごとにまとめてある。
**`Labels.en` は `Localizable.xcstrings` の en と一致していなければならない。**
片方だけ直すと撮影は「見つからない」で失敗する。黙って別の絵を撮るよりよい
（提出物に混ざってから気づくことになるため）。

旧 7 枚（1206 × 2622）は `screenshots/_archive-1206x2622/` に退避した。
サイズが要件と違ううえ、品質タブを 1 枚も含んでいなかった。

---

## 1.1.0（build 11）の提出（2026-09-06）

### 提出の記録（2026-09-06）

**提出済み。審査の結果はこの記録の時点では出ていない。**

```
提出日        2026-09-06
ビルド        build 11（TestFlight にあるもの。1.1.0）
提出前ゲート   ./tools/check-release-ready.sh が 4 項目とも通過
              公開側 CI: runs/33999282066（success）
貼り付け原本   docs/store-1.1.0-paste.md
```

入力したもの:

```
日本語   説明を差し替え（公開中のものが古く、アプリの警告と食い違っていたため）
        このバージョンの新機能を新規入力
        プロモーションテキストは 1.0.0 と同じ文面（版ごとの欄のため再入力）
        スクリーンショットは 1.0.0 のものを流用
英語     English (U.S.) ロケールをこのバージョンで新規追加
        サブタイトル / プロモーション / 説明 / キーワード / What's New
        スクリーンショットは app/screenshots-en/ の 01〜09
共通     審査メモに 1.1.0 の変更点の段落を追加
```

審査で Guideline 1.4.2 を再度指摘された場合は `docs/appeal-1.4.2.md` の返信文を
使う。1.0.0 のときはそれで通っている。

**公開されたら行うこと**: `CHANGELOG.md` の 1.1.0 の見出しの日付を公開日に改める。
次の作業に入る前に `project.yml` の `CURRENT_PROJECT_VERSION` を 12 に上げ、
`CHANGELOG.md` に「未リリース」節を作って「バージョンは 1.1.0（build 12）を
予定している。」を書く（`check-version.sh` がこの対応を見る）。

#### この提出で起きたこと（繰り返さないための記録）

公開リポジトリの CI が緑だと誤認したまま archive を上げた。実際にはその時点で
CI は落ちていた（英語ロケールで日本語の文言を検査していた 44 件。製品の欠陥では
なく、出荷されたバイナリに問題は無かった）。build 番号は消費され、取り返しが
つかない。**再発防止として `tools/check-release-ready.sh` を作った**（走行中の
CI も落とす）。経緯はスクリプト冒頭のコメントにある。

**build 11 は既に TestFlight に上がっている。**この節は、それを App Store の
審査に出すための記入内容と手順である。

提出前に必ず通すこと。通らなければ archive を上げてはならない（前節参照）。

```
cd app && ./tools/check-release-ready.sh <公開リポジトリのパス>
```

### このバージョンの新機能（日本語 / 4000 字）

```
■ 英語に対応しました

端末の言語が英語の場合、画面の表示が英語になります。日本語の表示は変わりません。

出典一覧では、日本語のガイドラインからの引用句は原文のまま残し、英語の説明と訳を
添えています。公式の英訳が無いガイドラインの引用を英訳に差し替えると、原典に無い
文字列を引用として示すことになるためです。

■ 脳転移 SRS 単発・標準（20 Gy/1 回）の出典を修正しました

従来 RTOG 90-05 を出典としていましたが、同試験の線量段階（最大径ごとの開始線量
18 / 15 / 12 Gy から 3 Gy 刻みで増量）に 20 Gy は存在しません。20 Gy/1 回の
前向き研究上の根拠は JLGK0901（腫瘍体積 4〜10 mL の辺縁線量 20 Gy）にあるため、
出典を付け替えました。

あわせて、脳転移 SRS 単発の 2 件に適用条件の注記を加えました。20 Gy は腫瘍体積
4〜10 mL（4 mL 未満は 22 Gy）、24 Gy は最大径 20 mm 以下かつ再発・既照射例が
対象です。線量だけを示すと、条件の付かない推奨線量に読めるためです。
```

### What's New（英語ロケール）

§「英語ロケール（English (U.S.)）の記入内容」の「このバージョンの新機能」を使う。

### 審査に関する情報に足す段落

既存のメモ（§第 3 段階 3）はそのまま使い、末尾に次を足す。**1.0.0 は
Guideline 1.4.2 で一度リジェクトされている**（2026-08-27、`docs/appeal-1.4.2.md`）。
別の審査官が同じ判定を繰り返す可能性があるため、変更点の説明でも「薬剤ではなく
放射線の線量である」ことを再度明示しておく。

```
WHAT CHANGED IN THIS VERSION (1.1.0)

1. English localization. The entire interface is now available in English. No
   calculation, threshold, or source was changed by this work.

   Quotations from Japanese guidelines (JASTRO Radiotherapy Planning Guidelines
   2024) are kept in the original Japanese with an English rendering alongside,
   because no official English edition exists and replacing the quotation with a
   translation would present a string that does not appear in the source.

2. Citation correction. The source for single-fraction stereotactic radiosurgery
   at 20 Gy for brain metastasis was RTOG 90-05. That trial escalated in 3 Gy
   steps from starting doses of 18 / 15 / 12 Gy by tumour diameter and never used
   a 20 Gy level, so it cannot be the source for that dose. The preset now cites
   JLGK0901, which prescribed 20 Gy to the lesion periphery for tumour volumes of
   4-10 mL. Conditions of applicability are now shown with both single-fraction
   presets.

As in previous versions, every dose in this app is a RADIATION dose in radiation
oncology. No medication is involved anywhere in the app.
```

### 手順（App Store Connect）

```
 1. PocketRT → 「+ バージョンまたはプラットフォーム」→ iOS → 1.1.0
 2. 「このバージョンの新機能」に上記の日本語テキスト
 3. 「ビルド」で TestFlight の build 11 を選ぶ
 4. 英語ロケールを追加（このバージョンのローカリゼーション → English (U.S.)）
      サブタイトル / プロモーションテキスト / 説明 / キーワード / What's New
      → すべて §「英語ロケール（English (U.S.)）の記入内容」から
      スクリーンショット → app/screenshots-en/ の 01〜09（10 は予備）
 5. 日本語のスクリーンショットは 1.0.0 のものを流用する（下記）
 6. 輸出コンプライアンス: 暗号化を使用していない
 7. 「App 審査に関する情報」: 連絡先は 1.0.0 のまま。メモに上記の段落を足す
 8. 年齢制限・App のプライバシー: 1.0.0 から変更なし
 9. 「審査へ提出」
```

**日本語のスクリーンショットを撮り直す必要はない。**日本語の表示は 1.1.0 で
変わっていない。20 Gy の注記が増えたのはプリセット選択シートだが、提出する
01〜09 にその画面は含まれない（計算 / 合算 / 換算 / 予定 / カレンダー / 品質 3 枚 /
免責）。撮り直すと機種・時刻・入力値が変わり、他の絵と揃わなくなる。

### 1.4.2 を再度指摘された場合

`docs/appeal-1.4.2.md` の「返信文（Resolution Center にそのまま貼る）」を使う。
1.0.0 のときはこれで通っている。争点は分類の誤り（薬剤ではなく放射線）であって、
資格の有無ではない。

---

## 第 3 段階: 一般公開の提出（TestFlight では要らなかったもの）

掲載情報（§第 2 段階）とスクリーンショットのほかに、**審査に出す前に必ず
埋める項目が 2 つある。** どちらも TestFlight の外部配信では求められない。

### 1. App のプライバシー（必須）

```
回答: 「データを収集していません」
```

**根拠**（2026-08-21 にコードで確認）

```
通信コード          URLSession / URLRequest / NWConnection いずれも 0 件
外部依存            SPM / CocoaPods / Carthage いずれも無し
解析・広告 SDK      Firebase / Analytics / AdMob / Sentry 等 0 件
トラッキング        AppTrackingTransparency 未使用
```

出典一覧から PubMed / DOI を開くリンクはあるが、開く先は利用者の Safari で
あって、アプリが何かを送るわけではない。**アプリ内ブラウザ（WKWebView）も
使っていない。**

#### プライバシーマニフェスト（`PrivacyInfo.xcprivacy`）

`app/PocketRT/PrivacyInfo.xcprivacy` に置いてある（2026-08-21 追加）。
理由の申告が必要な API（Required Reason API）を使うアプリはこのファイルを
求められ、**無いまま提出すると `ITMS-91053` で弾かれる。**

該当するのは UserDefaults だけ（`@AppStorage` 経由で免責への同意状態を保存）。
理由コードは `CA92.1`（アプリ自身の情報にアクセスするため）。

**App Store Connect の回答とこのファイルは一致していなければならない。**
片方だけ更新すると食い違う。

### 2. 年齢制限（必須）　★判断が要る

Apple の質問票に答えると、レーティングが自動で決まる。本アプリで論点に
なるのは 1 項目だけ。

```
医療/医療情報への言及    ★ 判断が要る
```

**本アプリの内容そのものが治療プロトコルと線量分割である。**「まれ／軽度」と
答えるのは実態に合わない。過小に申告すると審査で指摘されうる一方、
多めに申告しても年齢の下限が上がるだけで、対象（医療従事者）には影響しない。
**迷うなら重い方に倒す。**

そのほかの項目は、いずれも「なし」でよい。

```
暴力 / 性的表現 / 差別 / 賭博 / 飲酒・喫煙・薬物      すべて なし
無制限の Web アクセス                                 なし
   （出典リンクは Safari で開く。アプリ内ブラウザを持たない）
ユーザー生成コンテンツ                                 なし
   （自施設プリセット・基準は端末内のみ。他者と共有する経路が無い）
```

### 3. App 審査に関する情報（必須）

```
サインインが必要        いいえ（ログイン機能が無い）
連絡先（名）            ★記入
連絡先（姓）            ★記入
電話番号                ★記入
メールアドレス          ★記入
添付ファイル            不要
```

**連絡先は審査官が実際に連絡してくる先である。** 質問が来たときに気づかない
アドレスを入れると、返答がないまま却下されうる。

#### メモ（Notes）

ベータ版審査情報（§第 1 段階）の英文に、**判定機能についての説明を足した**もの。
この機能は「基準内 / 基準を超える」という臨床的な言明を画面に出すため、
何を根拠にしているのかを審査官に先に伝えておく。

```
PocketRT is a reference calculator for RADIATION dose in radiation oncology
(biologically effective dose, BED, and equivalent dose in 2 Gy fractions, EQD2).
It is NOT a drug dosage calculator — it does not compute or recommend any
medication dose, and it does not interact with any drug database.

Intended users are radiation oncology professionals (radiation oncologists and
medical physicists), not patients. The app is not a medical device and does not
diagnose, treat, or make treatment decisions.

METHODOLOGY AND SOURCES
Every formula used (linear-quadratic model) is shown in the app's Information
screen. The reference list cites the primary literature with PubMed IDs, and
distinguishes three source levels: primary literature, guideline, and
unidentified. No entry is currently in the third category.

PLAN QUALITY EVALUATION
The app compares user-entered dosimetric indices against published protocol
tables (RTOG 0813 / 0915 for lung SBRT; RTOG radiosurgery QA guidelines,
Shaw 1993, for cranial SRS/SRT). These are citations of published tables, not
recommendations by the app. The source of every judgement is displayed together
with the judgement itself, and limitations are stated on screen — for example,
that the cranial criteria define three measures while the app evaluates only
two, and that the referenced document predates IMRT/VMAT.

Users may also register their own institutional thresholds. When such a
user-defined criterion is selected, the app changes the wording away from the
protocol terms ("Per protocol" / "Minor deviation") and permanently displays a
notice stating that the judgement is based on criteria entered by the user and
does not indicate conformance to any published protocol.

DISCLAIMER
A disclaimer is presented on first launch and requires explicit consent. It
states that the app is for educational and reference purposes, that results do
not constitute clinical decisions, and that treatment decisions must be made
using institutional protocols, current guidelines (JASTRO / NCCN / ESTRO), and
the judgment of the attending physician and medical physicist. The disclaimer
remains readable from the Information screen after consent.

PRIVACY
The app works entirely offline. It contains no networking code, no third-party
SDKs, and no analytics. No account is required and no user data is collected.
Reference links to PubMed / DOI open in the user's own browser.
```

**サインインが要らないので、デモ用アカウントの用意も不要。** 審査官はインストール
してすぐ全機能を触れる。

### 4. 暗号化の輸出コンプライアンス

`Info.plist` に `ITSAppUsesNonExemptEncryption: false` を入れてあるため、
**提出のたびに聞かれることはない。** 独自の暗号化を行っておらず、
HTTPS すら使っていない（通信しない）。

### 5. 提出の手順

```
1. App Store Connect → PocketRT → 「＋ バージョンまたはプラットフォーム」
2. 掲載情報を入力（§記入内容（草案）をそのまま貼る）
3. スクリーンショット 9 枚を 01 → 09 の順で入れる
4. 「ビルド」で対象ビルドを選ぶ
5. 年齢制限の質問票に答える（上記 2）
6. 「App のプライバシー」に答える（上記 1）
7. 「App 審査に関する情報」に連絡先を入れる　★本人
8. 「バージョンのリリース」を選ぶ
9. 「審査へ提出」
```

#### リリース方法は「手動でリリース」を勧める

承認後に自動公開されると、**公開の瞬間を自分で選べない。** 学会や勉強会に
合わせたい、週末を避けたい、といった調整ができなくなる。初回は特に、
公開直後に自分で一通り触って確かめる時間を取れるほうがいい。

### 6. 医療系アプリの審査で見られやすい点

いずれも既に手当てしてある。**外さないこと。**

```
医療機器ではないことの明示    説明文末尾「ご利用にあたって」
使用前の免責への同意          起動時の同意画面（初回のみ）
判定の根拠が辿れること        出典一覧（情報画面 → 出典）
利用者が登録した基準の区別    判定パネルに常時表示する注記
```

**リジェクトされた場合、多くは「情報の追加要求」で終わる。** 対象利用者
（放射線治療に従事する医療従事者）と、診断・治療方針の決定を行うもので
ないことを、返信で改めて説明すれば通ることが多い。

---

## 注意

- **App Store Connect への入力は利用者本人が行う。** 資格情報を扱う操作は代行しない
- ★ の項目は本人しか決められない、または本人の連絡先が必要
