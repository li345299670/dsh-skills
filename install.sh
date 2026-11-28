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

curl -fsSL "https://github.com/$REPO/archive/refs/heads/$BRANCH.zip" -o "$ZIP"
unzip -q "$ZIP" -d "$TMP"

SRC="$(find "$TMP" -maxdepth 1 -type d -name 'dsh-skills-*' | head -1)"
[ -d "$SRC/skills" ] || { echo "包里没有 skills 目录"; exit 1; }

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

echo ""
echo "完成：$COUNT 个技能 -> $TARGET"
echo "重启 DSH 会话（或等下一轮技能目录刷新）即可使用。"
