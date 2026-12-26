# =============================================================================
# 模块化 Zsh 配置 - 主入口文件
# =============================================================================

# 基于当前文件位置推导配置路径，避免硬编码仓库目录
ZSH_BASE_DIR="${${(%):-%N}:A:h}"
DOTFILES_ROOT="${ZSH_BASE_DIR:h:h}"
ZSH_CONFIG_DIR="${ZSH_BASE_DIR}/config"
ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
ZSH_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/zsh"
ZSH_COMPDUMP="${ZSH_CACHE_DIR}/.zcompdump-${ZSH_VERSION}"

# 延迟队列：模块把「不必阻塞首个提示符」的初始化排进来，
# 由 plugins.zsh 的 zle -F 回调在提示符画出、ZLE 空闲后统一执行
typeset -ga _zsh_defer_cmds
zdefer() { _zsh_defer_cmds+=("$1") }

# 加载顺序：
#   path        - XDG / Homebrew / PATH
#   environment - 环境变量（LS_COLORS 需早于 performance 的 zstyle）
#   performance - fpath / 历史 / setopt / 补全样式（提供 _zsh_run_compinit）
#   keybindings - 快捷键
#   aliases     - 别名
#   node / fzf / lazy-loading - Node 路径、模糊搜索与 Python 环境
#   plugins     - 最后：starship + zle -F 延迟执行器（需收齐 zdefer 队列）
for _mod in path environment performance keybindings aliases node fzf lazy-loading plugins; do
  if [[ -r "${ZSH_CONFIG_DIR}/${_mod}.zsh" ]]; then
    source "${ZSH_CONFIG_DIR}/${_mod}.zsh"
  else
    print -u2 "⚠️  Config file not found: ${ZSH_CONFIG_DIR}/${_mod}.zsh"
  fi
done
unset _mod ZSH_BASE_DIR

# Kaku 集成：保留它的全部 shell 功能（Smart Tab、AI 修复、`k`、选区快捷键、语义提示区、
# ssh/sudo 包装），但不重复加载插件，也不占首个提示符前的时间：
# 由 plugins.zsh 的延迟执行器在首个提示符画出后调用 _kaku_init，
# 位置在 compinit / autosuggestions 之后、fzf / zoxide / 语法高亮之前。
# 下面的 source 行保持 Kaku 安装脚本认可的原样（它按这一行判断是否已集成），只是包进了函数。
[[ ":$PATH:" != *":$HOME/.config/kaku/zsh/bin:"* ]] && export PATH="$HOME/.config/kaku/zsh/bin:$PATH" # Kaku PATH Integration

_kaku_init() {
  local _ki_f _ki_hla=${options[hashlistall]}
  local -a _ki_stubs _ki_path=("${path[@]}")
  # zoxide 与语法高亮此时还没加载：放临时占位，让 kaku.zsh 跳过自带的 zsh-z / fast-syntax-highlighting
  for _ki_f in compinit _zsh_autosuggest_start _zsh_highlight __zoxide_z; do
    (( ${+functions[$_ki_f]} )) || { functions[$_ki_f]=':'; _ki_stubs+=$_ki_f; }
  done
  # starship 已由 plugins.zsh 初始化；kaku.zsh 只在 `command -v starship` 成功时才再来一遍，
  # source 期间把它从 PATH 藏起来。关掉 HASH_LIST_ALL，免得 kaku.zsh 里的 $+commands[g]
  # 为了查一个名字把整个 PATH 建成哈希表。
  (( ${+functions[prompt_starship_precmd]} )) && path=(${path:#$HOMEBREW_PREFIX/bin})
  # 不能用 local_options：那会把 kaku.zsh 设置的全部选项一并撤销
  unsetopt hash_list_all
  # 编译成 .zwc：Kaku 更新重写该文件后 .zwc 变旧，zsh 自动忽略，下次启动重新编译
  [[ -f "$HOME/.config/kaku/zsh/kaku.zsh" ]] && _zsh_compile_cache "$HOME/.config/kaku/zsh/kaku.zsh" 2>/dev/null
[[ -f "$HOME/.config/kaku/zsh/kaku.zsh" ]] && source "$HOME/.config/kaku/zsh/kaku.zsh" # Kaku Shell Integration

  # 撤掉占位、恢复 PATH；恢复被 kaku.zsh 覆盖的个人设置
  path=("${_ki_path[@]}")
  [[ $_ki_hla == on ]] && setopt hash_list_all
  (( ${#_ki_stubs} )) && unfunction $_ki_stubs
  export LSCOLORS='ExGxBxDxCxEgEdxbxgxcxd'
  alias ll='ls -alF' la='ls -A' l='ls -CF' ...='cd ../..'
}
