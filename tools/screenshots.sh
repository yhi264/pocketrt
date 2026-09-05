#!/bin/bash
# App Store 提出用スクリーンショットを撮る。
#
# 手で撮ると機種・OS・入力値・言語が撮影のたびに変わり、再現できない。
# 次のリリースで 1 枚だけ撮り直したいときに他の絵と揃わなくなる。
# 画面遷移と入力値は PocketRTUITests/ScreenshotTests.swift に固定してある。
#
# 機種は iPhone 17 Pro Max（1320 × 2868）。App Store Connect が必須とする
# 6.9 インチの解像度と一致する。
set -euo pipefail

cd "$(dirname "$0")/.."

DEVICE_NAME="${DEVICE_NAME:-iPhone 17 Pro Max}"
BUNDLE_ID="jp.yoshiki.PocketRT"

# 撮影する言語。App Store のロケールごとに 1 組ずつ要る。
#   LOCALE=ja  → screenshots/          （既定。従来の出力先を変えない）
#   LOCALE=en  → screenshots-en/
# 出力先を言語で分けるのは、同じファイル名で撮るため。名前を言語で変えると、
# ストアに入れる人が「どれがどの言語の何枚目か」を毎回読み解くことになる。
LOCALE="${LOCALE:-ja}"
case "$LOCALE" in
  ja)
    OUT_DIR="${OUT_DIR:-screenshots}"
    TEST_METHOD="testCaptureAppStoreScreenshots"
    FIXTURE="tools/screenshot-fixtures/custom-protocols.json"
    ;;
  en)
    OUT_DIR="${OUT_DIR:-screenshots-en}"
    TEST_METHOD="testCaptureAppStoreScreenshotsInEnglish"
    FIXTURE="tools/screenshot-fixtures/custom-protocols-en.json"
    ;;
  *)
    echo "error: LOCALE は ja か en（指定値: $LOCALE）" >&2
    exit 1
    ;;
esac
echo "==> 言語: ${LOCALE}（出力先 ${OUT_DIR}）"
DERIVED="build"
RESULT="$DERIVED/screenshots.xcresult"

echo "==> シミュレータを用意（${DEVICE_NAME}）"
DEV=$(xcrun simctl list devices available \
      | grep -F "$DEVICE_NAME (" | head -1 \
      | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [ -z "$DEV" ]; then echo "機種が見つからない: $DEVICE_NAME" >&2; exit 1; fi

# 撮り終わったらシミュレータを終了する。この撮影は Simulator.app を開かないので、
# 起動したままでも画面には何も現れない。気づかないまま常駐すると、1 台あたり
# 300 個ほどのプロセスと 5GB 規模のメモリを食い続ける（2026-08-24 に実害あり。
# 4 日間居座って母艦をスワップに沈めた）。
#
# 落とすのは自分が起動したときだけ。Xcode やデバッグで既に使っている最中に
# このスクリプトを回しても、その作業を巻き添えにしない。
#
# trap は EXIT に掛ける。set -e でビルドやテストが途中で失敗しても、
# Ctrl-C で止めても、必ず後片付けが走る。
WAS_BOOTED=0
if xcrun simctl list devices | grep -F "$DEV" | grep -q "(Booted)"; then
  WAS_BOOTED=1
fi
trap '[ "$WAS_BOOTED" = 0 ] && xcrun simctl shutdown "$DEV" 2>/dev/null || true' EXIT

xcrun simctl boot "$DEV" 2>/dev/null || true
xcrun simctl bootstatus "$DEV" -b >/dev/null

echo "==> プロジェクトを生成"
xcodegen generate >/dev/null

echo "==> ビルド（テストを実行せずに）"
xcodebuild build-for-testing \
  -project PocketRT.xcodeproj -scheme PocketRT-Screenshots \
  -destination "id=$DEV" -derivedDataPath "$DERIVED" \
  -quiet

echo "==> アプリを入れて、撮影用の内容を仕込む"
# 免責同意の状態を毎回そろえる。アンインストールすると保存データも消えるので、
# 仕込みはこの後に行う。
xcrun simctl uninstall "$DEV" "$BUNDLE_ID" 2>/dev/null || true
APP=$(find "$DERIVED/Build/Products" -maxdepth 2 -name "PocketRT.app" | head -1)
xcrun simctl install "$DEV" "$APP"

CONTAINER=$(xcrun simctl get_app_container "$DEV" "$BUNDLE_ID" data)
mkdir -p "$CONTAINER/Library/Application Support"
# 自施設の判定基準（D2）。アプリ側にテスト用の注入口は作らない——判定基準を
# 起動引数から差し込める口を製品バイナリに残すと、臨床判断の根拠を外から
# 書き換えられることになる。保存ファイルを直接置く方が製品に痕跡を残さない。
cp "$FIXTURE" "$CONTAINER/Library/Application Support/custom-protocols.json"

echo "==> 撮影"
rm -rf "$RESULT"
xcodebuild test-without-building \
  -project PocketRT.xcodeproj -scheme PocketRT-Screenshots \
  -destination "id=$DEV" -derivedDataPath "$DERIVED" \
  -only-testing:"PocketRTUITests/ScreenshotTests/$TEST_METHOD" \
  -resultBundlePath "$RESULT" \
  -quiet

echo "==> 書き出し"
rm -rf "$OUT_DIR/_export"
xcrun xcresulttool export attachments \
  --path "$RESULT" --output-path "$OUT_DIR/_export" >/dev/null

# manifest.json が「添付の名前 → 実ファイル名」の対応を持っている。
# 添付名には XCTest が付ける連番と UUID（"01-simple-calc_0_A1B2....png"）が
# 混ざるので、落として素の名前に戻す。撮影した絵だけを採り、XCTest が
# 自動で付ける診断用の添付（UI 階層・イベント記録）は除く。
python3 - "$OUT_DIR" <<'EXTRACT'
import json, os, re, shutil, sys
out = sys.argv[1]
exp = os.path.join(out, "_export")
manifest = json.load(open(os.path.join(exp, "manifest.json")))
names = []
for entry in manifest:
    for att in entry.get("attachments", []):
        name = att.get("suggestedHumanReadableName") or att.get("exportedFileName")
        src = os.path.join(exp, att["exportedFileName"])
        if not name or not os.path.exists(src):
            continue
        base = re.sub(r"_\d+_[0-9A-Fa-f-]{36}(\.png)?$", "", name).removesuffix(".png")
        if not re.match(r"^\d\d-", base):
            continue
        shutil.copyfile(src, os.path.join(out, base + ".png"))
        names.append(base + ".png")
for n in sorted(names):
    print(f"    {n}")
print(f"==> {len(names)} 枚")
EXTRACT
rm -rf "$OUT_DIR/_export"

echo "==> 解像度の確認"
for f in "$OUT_DIR"/*.png; do
  printf "    %-34s %s x %s\n" "$(basename "$f")" \
    "$(sips -g pixelWidth "$f" | tail -1 | awk '{print $2}')" \
    "$(sips -g pixelHeight "$f" | tail -1 | awk '{print $2}')"
done
