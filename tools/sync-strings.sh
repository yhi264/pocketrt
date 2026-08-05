#!/bin/bash
#
# String Catalog（PocketRT/Localizable.xcstrings）をソースコードと同期する。
#
# xcodebuild は .stringsdata を生成するだけで、カタログへの反映は行わない
# （それは Xcode.app の役割）。コマンドラインでは xcstringstool sync が代替となる。
# CI はこのスクリプトを実行し、差分が出たらカタログが古いと判断して失敗する。
#
# 使い方: app/ ディレクトリから ./tools/sync-strings.sh
set -euo pipefail

cd "$(dirname "$0")/.."

CATALOG="PocketRT/Localizable.xcstrings"

if [ ! -f "$CATALOG" ]; then
  echo "error: $CATALOG が見つかりません" >&2
  exit 1
fi

echo "==> プロジェクトを生成"
xcodegen generate

# Pick an available iPhone simulator at runtime; names differ by Xcode version.
echo "==> シミュレータを選択"
SIM=$(xcrun simctl list devices available \
      | grep -oE '^ +iPhone [^(]+' \
      | sed 's/^ *//; s/ *$//' \
      | head -1)
if [ -z "$SIM" ]; then
  echo "error: 利用可能な iPhone シミュレータが見つかりません" >&2
  xcrun simctl list devices available >&2
  exit 1
fi
echo "    $SIM"

echo "==> ビルド（.stringsdata の生成）"
BUILD_LOG=$(mktemp)
trap 'rm -f "$BUILD_LOG"' EXIT
if ! xcodebuild build \
      -project PocketRT.xcodeproj \
      -scheme PocketRT \
      -destination "platform=iOS Simulator,name=$SIM" \
      CODE_SIGNING_ALLOWED=NO > "$BUILD_LOG" 2>&1; then
  echo "error: ビルドに失敗しました" >&2
  tail -40 "$BUILD_LOG" >&2
  exit 1
fi

# BUILD_DIR points at .../Build/Products; .stringsdata lives under Intermediates.noindex.
BUILD_DIR=$(xcodebuild -project PocketRT.xcodeproj -scheme PocketRT -showBuildSettings 2>/dev/null \
            | awk -F' = ' '/ BUILD_DIR = /{print $2; exit}')
if [ -z "$BUILD_DIR" ]; then
  echo "error: BUILD_DIR を特定できません" >&2
  exit 1
fi
DERIVED_ROOT="${BUILD_DIR%/Build/Products}"

echo "==> .stringsdata を収集"
ARGS=()
while IFS= read -r f; do
  ARGS+=(--stringsdata "$f")
done < <(find "$DERIVED_ROOT/Build/Intermediates.noindex" -name '*.stringsdata' 2>/dev/null)

if [ ${#ARGS[@]} -eq 0 ]; then
  echo "error: .stringsdata が1件も見つかりません。SWIFT_EMIT_LOC_STRINGS が YES か確認してください" >&2
  exit 1
fi
echo "    $(( ${#ARGS[@]} / 2 )) ファイル"

# xcstringstool matches the .xcstrings filename against the table name recorded
# in the .stringsdata (here: "Localizable"). A renamed copy silently drops
# every entry, so always sync the file in place.
echo "==> カタログを同期"
xcrun xcstringstool sync "$CATALOG" "${ARGS[@]}"

echo "==> 完了: $(python3 -c "import json,sys; print(len(json.load(open('$CATALOG'))['strings']))") 件"
