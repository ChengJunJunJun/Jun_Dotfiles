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
