#!/usr/bin/env bash
# 安装 LearnAnchor 单入口技能包与 10 条 Claude Code 命令。
# 用法：bash install.sh [--scope project|user] [--target DIR] [--force] [--dry-run]
set -eu
scope="project"; force=0; dry=0; target="$(pwd)"
while [ $# -gt 0 ]; do
  case "$1" in
    --scope) scope="${2:-}"; shift 2 ;;
    --scope=*) scope="${1#*=}"; shift ;;
    --target) target="${2:-}"; shift 2 ;;
    --target=*) target="${1#*=}"; shift ;;
    --force|-f) force=1; shift ;;
    --dry-run) dry=1; shift ;;
    -h|--help) sed -n '2p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 1 ;;
  esac
done
case "$scope" in
  project) claude_root="$target/.claude" ;;
  user) claude_root="$HOME/.claude" ;;
  *) echo "scope 只能是 project 或 user" >&2; exit 1 ;;
esac
script_dir="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$script_dir/../.." && pwd)"
src_skill="$repo/skills/learn-anchor"
src_commands="$repo/adapters/claude-code/commands"
[ -f "$src_skill/SKILL.md" ] || { echo "找不到 $src_skill/SKILL.md，请在完整仓库内运行。" >&2; exit 1; }
skills_dir="$claude_root/skills"; commands_dir="$claude_root/commands"
get_version() { if [ -f "$1/VERSION" ]; then tr -d '[:space:]' < "$1/VERSION"; else echo "未知"; fi; }
new_version="$(get_version "$src_skill")"; dst_skill="$skills_dir/learn-anchor"
if [ -e "$dst_skill" ]; then old_version="$(get_version "$dst_skill")"; version_note="$old_version -> $new_version"; else version_note="$new_version（新安装）"; fi

if [ "$dry" -eq 1 ]; then
  echo "版本：$version_note"
  echo "预览（未写入）：$src_skill -> $dst_skill"
  for src in "$src_commands"/*.md; do
    name="$(basename "$src")"
    if [ -e "$commands_dir/$name" ] && ! cmp -s "$src" "$commands_dir/$name" && [ "$force" -ne 1 ]; then
      echo "  - $name（将跳过：同名命令已存在）"
    else
      echo "  + $name"
    fi
  done
  exit 0
fi

mkdir -p "$skills_dir" "$commands_dir"
stamp="$(date +%Y%m%d-%H%M%S)"; installed=0; skipped=0; backups=""
if [ -e "$dst_skill" ]; then backups="$dst_skill.bak-$stamp"; mv "$dst_skill" "$backups"; fi
cp -R "$src_skill" "$dst_skill"; installed=$((installed + 1)); echo "  + skills/learn-anchor"
for src in "$src_commands"/*.md; do
  name="$(basename "$src")"; dst="$commands_dir/$name"
  if [ -e "$dst" ]; then
    if cmp -s "$src" "$dst"; then skipped=$((skipped + 1)); echo "  - $name（已是最新）"; continue; fi
    if [ "$force" -ne 1 ]; then skipped=$((skipped + 1)); echo "  - $name（同名命令已存在，用 --force 覆盖）"; continue; fi
  fi
  cp "$src" "$dst"; installed=$((installed + 1)); echo "  + commands/$name"
done
if [ "$scope" = "project" ] && [ -e "$HOME/.claude/skills/learn-anchor" ]; then
  echo "警告：用户级 $HOME/.claude/skills/learn-anchor 也存在。优先级为 企业 > 用户 > 项目，用户级会遮蔽项目级，建议只保留一处。" >&2
fi
missing=""
[ -f "$dst_skill/SKILL.md" ] || missing="$missing SKILL.md"
for ref in "$src_skill"/references/*.md; do
  [ -f "$dst_skill/references/$(basename "$ref")" ] || missing="$missing $(basename "$ref")"
done
if [ -n "$missing" ]; then echo "安装校验失败，缺少：$missing" >&2; exit 1; fi
echo "作用域：$scope（$claude_root）"
echo "版本：$version_note"
echo "已安装：$installed 项，跳过：$skipped 项"
[ -n "$backups" ] && echo "旧版本备份：$backups"
echo "完成。重启会话后生效；输入 / 可查看命令。"
