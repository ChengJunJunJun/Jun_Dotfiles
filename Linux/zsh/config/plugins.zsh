# 插件全部来自 apt；首个提示符画出、终端空闲后才加载，不拖慢启动。

_zsh_defer_run() {
  local fd=$1 f
  zle -F $fd
  exec {fd}<&-

  _zsh_run_compinit   # 必须最先，后面的补全才能注册

  for f in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
           /usr/share/doc/fzf/examples/key-bindings.zsh \
           /usr/share/doc/fzf/examples/completion.zsh; do
    [[ -r $f ]] && source $f
  done
  (( ${+commands[zoxide]} )) && eval "$(zoxide init zsh)"

  # 语法高亮必须最后
  f=/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  [[ -r $f ]] && source $f

  (( ${+functions[_zsh_autosuggest_start]} )) && _zsh_autosuggest_start
  unfunction _zsh_defer_run
  zle -R
}

# /dev/null 立即可读：提示符画好、ZLE 空闲时触发回调
exec {_zsh_defer_fd}< /dev/null
zle -F $_zsh_defer_fd _zsh_defer_run
