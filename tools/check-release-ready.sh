#!/bin/bash
#
# App Store Connect へ archive を上げる前のゲート。
#
# 2026-09-06、公開リポジトリの CI が緑だと誤認したまま build 11 の archive を
# 上げてしまった。実際にはその時点で CI は落ちていた（英語ロケールで日本語の
# 文言を検査していた 44 件）。今回は製品の欠陥ではなく実害は出なかったが、
# 「CI の結果を目で見て確認する」運用に頼っていたのが原因である。
#
# **build 番号は取り返しがつかない。** App Store Connect は同じ CFBundleVersion を
# 二度受け取らない。上げてしまえばその番号は消費され、作り直すなら次の番号になる。
# 提出は巻き戻せない工程なので、機械で止める。
#
# 使い方: app/ ディレクトリから
#   ./tools/check-release-ready.sh <公開リポジトリのパス>
#
# 見るもの:
#   1. 版番号が 3 か所で整合している（check-version.sh）
#   2. ローカルに未コミットの変更が無い
#   3. 公開リポジトリがローカルと同期されている
#   4. その公開コミットで CI が成功している
set -euo pipefail

cd "$(dirname "$0")/.."

TARGET="${1:-}"
if [ -z "$TARGET" ]; then
  echo "使い方: $0 <公開リポジトリのパス>" >&2
  exit 2
fi
if [ ! -d "$TARGET/.git" ]; then
  echo "error: $TARGET は git リポジトリではありません" >&2
  exit 1
fi

REPO=$(git -C "$TARGET" remote get-url origin 2>/dev/null \
       | sed -E 's#.*github\.com[:/]##; s#\.git$##')
if [ -z "$REPO" ]; then
  echo "error: $TARGET の origin から GitHub のリポジトリ名を取れません" >&2
  exit 1
fi

FAILED=0
fail() { echo "    ✘ $1" >&2; FAILED=1; }
pass() { echo "    ✔ $1"; }

# --- 1. 版番号 ----------------------------------------------------------
echo "==> 1. 版番号の整合"
if ./tools/check-version.sh > /tmp/pocketrt-version-check.log 2>&1; then
  sed 's/^/    /' /tmp/pocketrt-version-check.log
else
  sed 's/^/    /' /tmp/pocketrt-version-check.log >&2
  fail "版番号が食い違っています"
fi

# --- 2. 作業ツリー ------------------------------------------------------
#
# 未コミットのまま archive すると、出荷したソースがどのコミットなのか
# 後から特定できない。論文が公開リポジトリのコミットを引く以上、
# 「出荷物 = あるコミット」が言えない状態で提出してはならない。
echo "==> 2. ローカルの作業ツリー"
DIRTY=$(git status --porcelain -- . | grep -v '^??' || true)
if [ -n "$DIRTY" ]; then
  printf '%s\n' "$DIRTY" | sed 's/^/        /' >&2
  fail "app/ に未コミットの変更があります"
else
  pass "未コミットの変更なし（HEAD $(git rev-parse --short HEAD)）"
fi

# --- 3. 公開リポジトリとの同期 ------------------------------------------
echo "==> 3. 公開リポジトリとの同期"
if ./tools/sync-public.sh --check "$TARGET" > /tmp/pocketrt-sync-check.log 2>&1; then
  pass "公開リポジトリはローカルと同期されています"
else
  grep -E "…|error" /tmp/pocketrt-sync-check.log | sed 's/^/        /' >&2 || true
  fail "公開リポジトリがローカルとずれています（先に同期して push してください）"
fi

# --- 4. 公開側の CI -----------------------------------------------------
#
# ここが今回の抜け穴だった。緑であることを人の目に頼らず、対象コミットの
# 結論を API で取る。走っている最中（in_progress）も落とす。**走行中に
# 提出したのが今回の事象である。**
echo "==> 4. 公開リポジトリの CI"
git -C "$TARGET" fetch --quiet origin 2>/dev/null || true
LOCAL_SHA=$(git -C "$TARGET" rev-parse HEAD)
REMOTE_SHA=$(git -C "$TARGET" rev-parse origin/main 2>/dev/null || echo "")
if [ -n "$REMOTE_SHA" ] && [ "$LOCAL_SHA" != "$REMOTE_SHA" ]; then
  fail "公開リポジトリのローカル ($(echo "$LOCAL_SHA" | cut -c1-7)) と origin/main ($(echo "$REMOTE_SHA" | cut -c1-7)) が違います。push してください"
fi

# 値は 1 行ずつ取り出す。eval でシェル変数に流し込むと、URL や結論の文字列に
# よってはクォートが壊れる（実際に壊れた）。
RUN_FIELDS=$(gh run list -R "$REPO" --workflow CI --commit "$LOCAL_SHA" --limit 1 \
             --json status,conclusion,url \
             --jq '.[0] | "\(.status)\n\(.conclusion)\n\(.url)"' 2>/dev/null || true)

if [ -z "$RUN_FIELDS" ]; then
  fail "コミット $(echo "$LOCAL_SHA" | cut -c1-7) の CI 実行が見つかりません（push 直後なら少し待つ）"
else
  RUN_STATUS=$(printf '%s\n' "$RUN_FIELDS" | sed -n 1p)
  RUN_CONCLUSION=$(printf '%s\n' "$RUN_FIELDS" | sed -n 2p)
  RUN_URL=$(printf '%s\n' "$RUN_FIELDS" | sed -n 3p)
  case "$RUN_STATUS:$RUN_CONCLUSION" in
    completed:success)
      pass "CI 成功（${RUN_URL}）"
      ;;
    completed:*)
      fail "CI が失敗しています: ${RUN_CONCLUSION}（${RUN_URL}）"
      ;;
    *)
      # 今回の事象そのもの。走行中を「たぶん通る」で通してはならない。
      fail "CI がまだ終わっていません: ${RUN_STATUS}（${RUN_URL}）"
      ;;
  esac
fi

echo
if [ "$FAILED" = 1 ]; then
  echo "==> 提出できる状態ではありません。上の ✘ を解消してから archive してください。" >&2
  exit 1
fi

VERSION=$(grep -E '^\s*MARKETING_VERSION:' project.yml | sed -E 's/.*"([^"]+)".*/\1/')
BUILD=$(grep -E '^\s*CURRENT_PROJECT_VERSION:' project.yml | sed -E 's/.*"([^"]+)".*/\1/')
cat <<EOF
==> 提出できます: ${VERSION} (build ${BUILD})

    提出したあとに行うこと（次のゲートを効かせるために必要）:

    1. CHANGELOG.md の「未リリース」を
       「## ${VERSION} — <配布日>（build ${BUILD}）」の見出しに変える
    2. 次の作業に入る前に project.yml の CURRENT_PROJECT_VERSION を上げる

    これをやらないと、次に check-version.sh が「build 番号が前回リリースから
    増えていない」ことを検出できない。App Store Connect は同じ
    CFBundleVersion を二度受け取らないため、番号の使い回しは提出の場で落ちる。
EOF
