# =============================================================================
# Ubuntu Zsh 配置入口
# 原则：快、够用。插件全部来自 apt，启动时不联网；重的东西等提示符出来后再加载。
# =============================================================================

ZSH_BASE_DIR="${${(%):-%N}:A:h}"
DOTFILES_ROOT="${ZSH_BASE_DIR:h:h}"
ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
ZSH_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/zsh"
ZSH_COMPDUMP="${ZSH_CACHE_DIR}/.zcompdump-${ZSH_VERSION}"

for _mod in environment performance keybindings aliases robotics python fzf prompt plugins; do
  source "${ZSH_BASE_DIR}/config/${_mod}.zsh"
done
unset _mod ZSH_BASE_DIR
