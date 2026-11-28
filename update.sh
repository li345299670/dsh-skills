#!/usr/bin/env bash
# dsh-skills updater: 把已安装的技能更新到 GitHub 上的最新版
set -euo pipefail

TARGET="${HOME}/.dsh/skills"
REPO="li345299670/dsh-skills"
BRANCH="main"
CHECK_ONLY=0

while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2 ;;
    --target=*) TARGET="${1#*=}"; shift ;;
    --repo) REPO="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    --check) CHECK_ONLY=1; shift ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数：$1"; exit 2 ;;
  esac
done

echo "==> 获取远端版本 $REPO@$BRANCH"
TMP="$(mktemp -d)"
ZIP="$TMP/repo.zip"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "https://codeload.github.com/$REPO/zip/refs/heads/$BRANCH" -o "$ZIP"

if command -v unzip >/dev/null 2>&1; then
  unzip -q "$ZIP" -d "$TMP"
elif tar -xf "$ZIP" -C "$TMP" 2>/dev/null; then
  :
elif command -v python >/dev/null 2>&1; then
  python -c "import sys,zipfile;zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$ZIP" "$TMP"
else
  echo "解压失败：需要 unzip、tar 或 python 之一"; exit 1
fi

SRC="$(find "$TMP" -maxdepth 1 -type d -name 'dsh-skills-*' | head -1)"
[ -n "$SRC" ] && [ -d "$SRC/skills" ] || { echo "包里没有 skills 目录"; exit 1; }

REMOTE_VER="$(cat "$SRC/VERSION" 2>/dev/null | head -1 || true)"
[ -n "$REMOTE_VER" ] || REMOTE_VER="(未知)"

if [ "$CHECK_ONLY" -eq 1 ]; then
  echo "远端版本：$REMOTE_VER"
  CHANGED=0
  for d in "$SRC"/skills/*/; do
    name="$(basename "$d")"
    dest="$TARGET/$name"
    if [ ! -e "$dest" ]; then echo "  未安装 $name"; CHANGED=$((CHANGED+1)); continue; fi
    diff -rq "$dest" "$d" >/dev/null 2>&1 || { echo "  有更新 $name"; CHANGED=$((CHANGED+1)); }
  done
  [ "$CHANGED" -eq 0 ] && echo "已是最新" || echo "共 $CHANGED 个技能可更新/待安装"
  exit 0
fi

mkdir -p "$TARGET"
STAMP="$(date +%Y%m%d%H%M%S)"
NEW=0; UP=0; SAME=0
for d in "$SRC"/skills/*/; do
  name="$(basename "$d")"
  dest="$TARGET/$name"
  if [ ! -e "$dest" ]; then
    cp -r "$d" "$dest"; NEW=$((NEW+1)); echo "  + 新增 $name"
  elif diff -rq "$dest" "$d" >/dev/null 2>&1; then
    SAME=$((SAME+1)); echo "  = 已最新 $name"
  else
    mv "$dest" "$dest.bak-$STAMP"
    cp -r "$d" "$dest"
    UP=$((UP+1)); echo "  ↑ 更新 $name（旧版已备份为 $name.bak-$STAMP）"
  fi
done

printf 'remote_version: %s\nupdated_at: %s\n' "$REMOTE_VER" "$(date -Iseconds)" > "$TARGET/.dsh-skills-version"

echo ""
echo "完成：更新 $UP / 新增 $NEW / 已最新 $SAME（远端版本 $REMOTE_VER）"
echo "重启 DSH 会话（或等下一轮技能目录刷新）后生效。"
