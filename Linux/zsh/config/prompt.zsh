# 提示符：目录、Git 分支、Python / ROS 环境、上条命令是否失败
# 纯 zsh 实现，画一次提示符不启动任何子进程

export VIRTUAL_ENV_DISABLE_PROMPT=1
setopt PROMPT_SUBST

_prompt_git_branch() {
  _PROMPT_GIT=''
  local dir=$PWD git head
  while [[ ! -e $dir/.git ]]; do
    [[ $dir == / ]] && return 0
    dir=${dir:h}
  done
  git=$dir/.git
  # worktree / submodule 的 .git 是文件，内容为 "gitdir: 路径"
  if [[ -f $git ]]; then
    git=${"$(<$git)"#gitdir: }
    [[ $git == /* ]] || git=$dir/$git
  fi
  [[ -r $git/HEAD ]] || return 0
  head=$(<$git/HEAD)
  case $head in
    ('ref: refs/heads/'*) head=${head#ref: refs/heads/} ;;
    (*) head=${head[1,7]} ;;
  esac
  # 分支名里的 % 会被提示符展开，转义
  _PROMPT_GIT=" %F{magenta}${head//\%/%%}%f"
}

_prompt_env() {
  _PROMPT_ENV=''
  if [[ -n ${VIRTUAL_ENV:-} ]]; then
    local name=${VIRTUAL_ENV:t}
    [[ $name == .venv ]] && name=${VIRTUAL_ENV:h:t}
    _PROMPT_ENV=" %F{yellow}py:${name//\%/%%}%f"
  elif [[ -n ${CONDA_DEFAULT_ENV:-} ]]; then
    _PROMPT_ENV=" %F{yellow}conda:${CONDA_DEFAULT_ENV//\%/%%}%f"
  fi
  [[ -n ${ROS_DISTRO:-} ]] && _PROMPT_ENV+=" %F{green}ros:${ROS_DISTRO}%f"
  return 0
}

# 竖线光标
_prompt_cursor() { print -n '\e[5 q' }

autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_git_branch
add-zsh-hook precmd _prompt_env
add-zsh-hook precmd _prompt_cursor

# SSH 登录时显示主机名，避免和本机终端搞混
_PROMPT_HOST=''
[[ -n ${SSH_CONNECTION:-} ]] && _PROMPT_HOST='%F{green}%n@%m%f '
PROMPT='${_PROMPT_HOST}%B%F{cyan}%~%f%b${_PROMPT_GIT}${_PROMPT_ENV}'$'\n''%(?.%F{green}.%F{red})❯%f '
