# 历史 / 行为选项 / 补全（compinit 由 plugins.zsh 在首个提示符之后调用）

[[ -d "$ZSH_CACHE_DIR" && -d "$ZSH_STATE_DIR" ]] || mkdir -p "$ZSH_CACHE_DIR" "$ZSH_STATE_DIR"

typeset -gU fpath
fpath=("$HOME/.local/share/zsh/site-functions"(N-/) "$HOME/.grok/completions/zsh"(N-/) $fpath)

HISTFILE="$ZSH_STATE_DIR/history"
HISTSIZE=120000
SAVEHIST=100000
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_SPACE HIST_IGNORE_ALL_DUPS \
       HIST_SAVE_NO_DUPS HIST_EXPIRE_DUPS_FIRST HIST_VERIFY HIST_REDUCE_BLANKS
setopt AUTO_CD INTERACTIVE_COMMENTS EXTENDED_GLOB PIPE_FAIL NO_BEEP COMPLETE_IN_WORD ALWAYS_TO_END

_zsh_run_compinit() {
  zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
  zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
  zstyle ':completion:*' menu select
  zstyle ':completion:*' rehash true
  zstyle ':completion:*' special-dirs false
  zstyle ':completion:*' squeeze-slashes true
  zstyle ':completion:*' use-cache on
  zstyle ':completion:*' cache-path "$ZSH_CACHE_DIR"

  autoload -Uz compinit
  # 每天完整扫描一次，其余时间直接用缓存
  if [[ ! -s $ZSH_COMPDUMP || -n "$ZSH_COMPDUMP"(#qN.mh+24) ]]; then
    compinit -d "$ZSH_COMPDUMP" && touch "$ZSH_COMPDUMP"
  else
    compinit -C -d "$ZSH_COMPDUMP"
  fi
}
