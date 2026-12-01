#!/usr/bin/env bash
set -euo pipefail

TARGET="${HOME}/.dsh/skills"
REPO="li345299670/dsh-skills"
BRANCH="main"

while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2 ;;
    --target=*) TARGET="${1#*=}"; shift ;;
    --repo) REPO="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    *) echo "未知参数：$1"; exit 2 ;;
  esac
done

echo "==> 下载 $REPO ($BRANCH)"
TMP="$(mktemp -d)"
ZIP="$TMP/repo.zip"
trap 'rm -rf "$TMP"' EXIT

# codeload 比 github.com/archive 快得多（实测 1s vs 15s）
curl -fsSL "https://codeload.github.com/$REPO/zip/refs/heads/$BRANCH" -o "$ZIP"

# 解压：unzip → tar(bsdtar 支持 zip) → python，三选一，Windows Git Bash 常没有 unzip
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

mkdir -p "$TARGET"
STAMP="$(date +%Y%m%d%H%M%S)"
COUNT=0
for d in "$SRC"/skills/*/; do
  name="$(basename "$d")"
  dest="$TARGET/$name"
  if [ -e "$dest" ]; then
    mv "$dest" "$dest.bak-$STAMP"
    echo "   备份旧版 -> $name.bak-$STAMP"
  fi
  cp -r "$d" "$dest"
  echo "   已安装 $name"
  COUNT=$((COUNT+1))
done

REMOTE_VER="$(head -1 "$SRC/VERSION" 2>/dev/null || true)"
printf 'remote_version: %s\ninstalled_at: %s\n' "${REMOTE_VER:-(未知)}" "$(date -Iseconds)" > "$TARGET/.dsh-skills-version"

echo ""
echo "完成：$COUNT 个技能 -> $TARGET"
echo "重启 DSH 会话（或等下一轮技能目录刷新）即可使用。"
