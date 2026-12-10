#!/bin/bash
# 把仓库里的 skills/*/agents/ 同步到 Claude Code 的用户级 agents 目录。
# skill 本体不再从这里发布：flashcard、deepseek-web-search 由 ~/agent-env 的
# bin/skills-sync.mjs 按 commit 从本仓库拉取成 vendored 副本，再软链到两个 agent。
set -eu
REPO="$(cd "$(dirname "$0")" && pwd)"

# Claude Code 递归扫描 ~/.claude/agents/，按 skill 名分目录避免与其他 agent 冲突
AGENTS_DEST="$HOME/.claude/agents"
for src in "$REPO"/skills/*/agents/; do
  [ -d "$src" ] || continue
  name="$(basename "$(dirname "$src")")"
  mkdir -p "$AGENTS_DEST/$name"
  rsync -a --delete --exclude=.DS_Store "$src" "$AGENTS_DEST/$name/"
done
