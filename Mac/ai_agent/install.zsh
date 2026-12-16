#!/bin/zsh
set -eu
AI=${0:A:h}
failed=0

link_file() {
  local src=$1 dst=$2
  if [[ ! -e $src ]]; then
    print -u2 "缺少来源：$src"
    failed=1
  elif [[ -L $dst && $dst -ef $src ]]; then
    return 0
  elif [[ -e $dst || -L $dst ]]; then
    print -u2 "保留已有文件或链接：$dst"
    failed=1
  else
    mkdir -p "${dst:h}"
    ln -s "$src" "$dst"
  fi
}

for file in settings.json CLAUDE.md statusline.sh hooks/check-skills.zsh; do
  link_file "$AI/claude/$file" "$HOME/.claude/$file"
done
for file in config.toml keybindings.json; do
  link_file "$AI/codex/$file" "$HOME/.codex/$file"
done
link_file "$AI/opencode/opencode.jsonc" "$HOME/.config/opencode/opencode.jsonc"
link_file "$AI/shared/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
link_file "$AI/shared/AGENTS.md" "$HOME/.codex/AGENTS.md"

# Codex 和 OpenCode 都会发现 ~/.agents/skills；Claude 使用自己的技能目录。
for skill in "$AI"/shared/skills/*(N-/); do
  if [[ ! -f $skill/SKILL.md ]]; then
    print -u2 "缺少技能说明：$skill/SKILL.md"
    failed=1
    continue
  fi
  for dir in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
    link_file "$skill" "$dir/${skill:t}"
  done
done

surge=/Applications/Surge.app/Contents/Resources/Skills/surge
if [[ -f $surge/SKILL.md ]]; then
  link_file "$surge" "$HOME/.claude/skills/surge"
  link_file "$surge" "$HOME/.codex/skills/surge"
fi
exit "$failed"
