# 别名

alias ls='ls --color=auto'
alias ll='ls -alFh'
alias la='ls -A'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
alias grep='grep --color=auto'
alias s.='exec zsh'

# 更新系统：保留确认步骤，先看清是否会更新 NVIDIA 驱动或内核
alias up='sudo apt update && sudo apt upgrade'

(( ${+commands[nvim]} )) && alias vim='nvim' vi='nvim'
(( ${+commands[fdfind]} && ! ${+commands[fd]} )) && alias fd='fdfind'
alias rga='rg --smart-case --hidden --follow --no-heading --line-number'

# 只让这一条命令走 Clash：px git clone ...
px() {
  local p="http://127.0.0.1:${CLASH_PORT:-7897}"
  http_proxy=$p https_proxy=$p HTTP_PROXY=$p HTTPS_PROXY=$p "$@"
}

update-ai() {
  npm update -g @anthropic-ai/claude-code @openai/codex || return $?
  (( ${+commands[grok]} )) && grok update
  return 0
}
alias codex-proxy='OPENAI_API_KEY=$MY_PROXY_KEY CODEX_HOME=$HOME/.codex-proxy codex'
