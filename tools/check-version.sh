#!/bin/bash
#
# バージョン番号の整合を確かめる。
#
# 番号は 3 か所に散っている。project.yml（正本）、そこから生成される
# project.pbxproj、そして CHANGELOG.md（人が読む記録）。手で直す場所が
# 複数あると、片方だけ上がった状態で提出物ができる。App Store Connect は
# CFBundleVersion の重複を弾くので、build 番号のずれは提出の場で初めて
# 露見することになる。ここで先に落とす。
#
# 使い方: app/ ディレクトリから ./tools/check-version.sh
set -euo pipefail

cd "$(dirname "$0")/.."

python3 - <<'CHECK'
import re, sys

def fail(msg):
    print("error: " + msg, file=sys.stderr)
    sys.exit(1)

# --- 正本: project.yml ---
spec = open("project.yml", encoding="utf-8").read()
m = re.search(r'^\s*MARKETING_VERSION:\s*"([^"]+)"', spec, re.M)
n = re.search(r'^\s*CURRENT_PROJECT_VERSION:\s*"([^"]+)"', spec, re.M)
if not m or not n:
    fail("project.yml から MARKETING_VERSION / CURRENT_PROJECT_VERSION を読めません")
version, build = m.group(1), n.group(1)
print(f"    project.yml        {version} (build {build})")

# --- 生成物: project.pbxproj ---
# xcodegen をかけ忘れたまま commit すると、ここだけ古い番号が残る。
pbx = open("PocketRT.xcodeproj/project.pbxproj", encoding="utf-8").read()
pbx_versions = set(re.findall(r"MARKETING_VERSION = ([^;]+);", pbx))
pbx_builds = set(re.findall(r"CURRENT_PROJECT_VERSION = ([^;]+);", pbx))
if pbx_versions != {version} or pbx_builds != {build}:
    fail(
        "project.pbxproj が project.yml と食い違います"
        f"（pbxproj: {sorted(pbx_versions)} / {sorted(pbx_builds)}）。"
        "xcodegen generate を実行してから commit してください"
    )
print(f"    project.pbxproj    一致")

# --- 人が読む記録: CHANGELOG.md ---
log = open("CHANGELOG.md", encoding="utf-8").read()
headings = re.findall(r"^## (.+)$", log, re.M)
if not headings:
    fail("CHANGELOG.md に見出しがありません")
top = headings[0]

released = [
    (h, re.match(r"^(\d+\.\d+\.\d+) — .*（build (\d+)）\s*$", h))
    for h in headings
]
released = [(h, mm) for h, mm in released if mm]

if top == "未リリース":
    # 未リリース節は、これから付ける番号を宣言する。宣言と project.yml が
    # ずれていると、リリース時に見出しへ写した番号が実体と違うことになる。
    body = log.split("## 未リリース", 1)[1].split("\n## ", 1)[0]
    decl = re.search(r"バージョンは (\d+\.\d+\.\d+)（build (\d+)）を予定している。", body)
    if not decl:
        fail(
            "未リリース節に「バージョンは X.Y.Z（build N）を予定している。」の"
            "行がありません。project.yml の番号と突き合わせられません"
        )
    if (decl.group(1), decl.group(2)) != (version, build):
        fail(
            f"CHANGELOG の未リリース節は {decl.group(1)} (build {decl.group(2)}) を"
            f"予定していますが、project.yml は {version} (build {build}) です"
        )
    print(f"    CHANGELOG.md       未リリース節が {version} (build {build}) を宣言")
    prev = released[0][1] if released else None
else:
    mm = re.match(r"^(\d+\.\d+\.\d+) — .*（build (\d+)）\s*$", top)
    if not mm:
        fail(f"CHANGELOG の先頭見出しの形式が読めません: {top!r}")
    if (mm.group(1), mm.group(2)) != (version, build):
        fail(
            f"CHANGELOG の先頭見出しは {mm.group(1)} (build {mm.group(2)}) ですが、"
            f"project.yml は {version} (build {build}) です"
        )
    print(f"    CHANGELOG.md       先頭見出しが {version} (build {build})")
    prev = released[1][1] if len(released) > 1 else None

# --- build 番号は必ず増える ---
# App Store Connect は同じ CFBundleVersion を二度受け取らない。
if prev:
    prev_version, prev_build = prev.group(1), prev.group(2)
    if int(build) <= int(prev_build):
        fail(
            f"build 番号が前回リリース（{prev_version}, build {prev_build}）から"
            f"増えていません: build {build}"
        )
    print(f"    build 番号         {prev_build} → {build}（増加）")

print("==> 整合しています")
CHECK
