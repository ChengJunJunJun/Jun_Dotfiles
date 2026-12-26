# =============================================================================
# 提示符 + 插件
# 用 zsh 原生的 zle -F 取代 zinit turbo：回调只在首个提示符已画出、
# ZLE 进入空闲时触发，效果等价，但省掉 zinit 自身 23.5ms 的 source 开销。
# 插件由 Homebrew 提供，更新随 up() 里的 brew upgrade 一起走。
# =============================================================================

# Starship：缓存 init 输出并编译成 .zwc。所有终端（含 Kaku）都走这里，
# kaku.zsh 自带的 starship 初始化在 .zshrc 中被跳过。
# 生成缓存时顺带消掉两处子进程：
#   PROMPT2="$(starship prompt --continuation)" 每次启动都 fork（约 10ms），
#     续行提示符只取决于配置，直接把结果写死；
#   未配置 right_format 时右提示符恒为空，RPROMPT 却在每次画提示符时多跑一次 starship，置空。
# starship 升级或 starship.toml 改动后自动重建。
() {
  local sb="$HOMEBREW_PREFIX/bin/starship"
  [[ -x $sb ]] || sb=${commands[starship]}
  if [[ -z $sb ]]; then
    print -u2 "⚠️  Starship not found. Install with: brew install starship"
    return
  fi
  # 缓存格式变了就换文件名，旧缓存不会被误用
  local sc="$ZSH_CACHE_DIR/starship-v2.zsh" cfg="${STARSHIP_CONFIG:-$HOME/.config/starship.toml}"
  if [[ ! -s $sc || $sb -nt $sc || $cfg -nt $sc ]]; then
    # 先写临时文件再改名：生成失败时保留旧缓存，并发启动也不会读到半个脚本
    local tmp="$sc.$$.tmp" init p2 line right=0
    local -a out
    [[ -r $cfg && $'\n'$(<$cfg) == *$'\n'right_format* ]] && right=1
    if init=$("$sb" init zsh --print-full-init) && [[ -n $init ]] &&
       p2=$("$sb" prompt --continuation); then
      for line in "${(@ps:\n:)init}"; do   # 不用 (f)：它会丢掉空行
        case $line in
          ('PROMPT2="$('*'prompt --continuation)"') line="PROMPT2=${(qq)p2}" ;;
          ("RPROMPT='\$("*'prompt --right'*) (( right )) || line="RPROMPT=''" ;;
        esac
        out+=("$line")
      done
      if print -rl -- "${out[@]}" >| $tmp && mv -f $tmp $sc; then
        _zsh_compile_cache $sc
      else
        rm -f $tmp
      fi
    fi
  fi
  [[ -s $sc ]] && source $sc
}

[[ -o interactive ]] || return 0

# Zoxide：保留原生 cd，用 z / zi 智能跳转。
# 排进 zdefer 而非直接 eval——zoxide 的 compdef 需要 compinit 已跑完才生效。
if [[ -x "$HOMEBREW_PREFIX/bin/zoxide" ]] || (( ${+commands[zoxide]} )); then
  zdefer 'eval "$(zoxide init zsh)"'
else
  print -u2 "⚠️  Zoxide not found. Install with: brew install zoxide"
fi

# ---------------------------------------------------------------------------
# 首个提示符画出后统一加载重量级组件
# ---------------------------------------------------------------------------
_zsh_defer_run() {
  local fd=$1 f
  zle -F $fd
  exec {fd}<&-

  # 必须最先：之后 zdefer 队列与插件里的 compdef 才真正生效
  _zsh_run_compinit

  for f in "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
           "$HOMEBREW_PREFIX/share/zsh-history-substring-search/zsh-history-substring-search.zsh"; do
    [[ -r "$f" ]] && source "$f"
  done

  # Kaku 集成（定义在 .zshrc）：要在 fzf 之前——fzf 会把 Kaku 的 Smart Tab 记为 Tab 的回退
  (( ${+functions[_kaku_init]} )) && { _kaku_init; unfunction _kaku_init }

  for f in "${_zsh_defer_cmds[@]}"; do eval "$f"; done   # fzf / zoxide
  unset _zsh_defer_cmds
  unfunction zdefer

  # fast-syntax-highlighting 必须最后：它会包装此前注册的所有 ZLE widget
  f="$HOMEBREW_PREFIX/opt/zsh-fast-syntax-highlighting/share/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"
  [[ -r "$f" ]] && source "$f"

  (( ${+functions[_zsh_autosuggest_start]} )) && _zsh_autosuggest_start
  if (( ${+widgets[history-substring-search-up]} )); then
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^[OA' history-substring-search-up
    bindkey '^[OB' history-substring-search-down
  fi
  bindkey '^U' backward-kill-line

  unfunction _zsh_defer_run
  zle -R
}

# /dev/null 立即可读，zle -F 会在首个提示符画出、ZLE 空闲时回调；
# 比 <(:) 少一次 fork
exec {_zsh_defer_fd}< /dev/null
zle -F $_zsh_defer_fd _zsh_defer_run
