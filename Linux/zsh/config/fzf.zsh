# fzf：Ctrl+R 搜历史，Ctrl+T 搜文件，Alt+C 搜目录（按键集成由 plugins.zsh 加载）

() {
  local fd
  if (( ${+commands[fdfind]} )); then fd=fdfind
  elif (( ${+commands[fd]} )); then fd=fd
  else return
  fi
  export FZF_DEFAULT_COMMAND="$fd --type f --hidden --exclude .git"
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND="$fd --type d --hidden --exclude .git"
}
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border --info=inline'
