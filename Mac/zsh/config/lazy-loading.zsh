# Python 环境：保留父 shell 的解释器优先级。
if [[ -n ${CONDA_PREFIX:-} && -d $CONDA_PREFIX/bin ]]; then
  path=("$CONDA_PREFIX/bin" $path)
fi
if [[ -n ${VIRTUAL_ENV:-} && -d $VIRTUAL_ENV/bin ]]; then
  path=("$VIRTUAL_ENV/bin" $path)
fi

# 首次调用才初始化。继承的 Conda 环境不应被 hook 自动切回 base。
conda() {
  local exe hook proxy=$functions[conda]
  for exe in "${CONDA_EXE:-}" /opt/miniconda3/bin/conda "$HOME/miniconda3/bin/conda" \
             "$HOMEBREW_PREFIX/Caskroom/miniconda/base/bin/conda"; do
    [[ -f $exe && -x $exe ]] && break
    exe=''
  done
  if [[ -z $exe ]]; then
    print -u2 'Conda not found. Install Miniconda or set CONDA_EXE.'
    return 127
  fi

  if (( ${CONDA_SHLVL:-0} > 0 )); then
    local -x CONDA_AUTO_ACTIVATE_BASE=false CONDA_AUTO_ACTIVATE=false
  fi
  # 分开判断命令和 eval 的状态：eval 空字符串也会成功。
  if hook=$("$exe" shell.zsh hook 2>/dev/null) && [[ -n $hook ]] && eval "$hook" &&
     [[ $functions[conda] != "$proxy" ]]; then
    conda "$@"
  elif [[ -r ${exe:h:h}/etc/profile.d/conda.sh ]] &&
       source "${exe:h:h}/etc/profile.d/conda.sh" && [[ $functions[conda] != "$proxy" ]]; then
    conda "$@"
  else
    # 无 hook 时仍允许直接运行，保留代理以便下次重试。
    "$exe" "$@"
  fi
}

uv() {
  unfunction uv
  eval "$(command uv generate-shell-completion zsh)" 2>/dev/null
  command uv "$@"
}

# 只管理自动激活的环境，不执行项目提供的 activate 脚本。
autoload -Uz add-zsh-hook
_auto_uv_deactivate() {
  [[ -n ${_AUTO_UV_VENV:-} ]] || return 0
  path=("${(@)path:#"$_AUTO_UV_VENV/bin"}")
  if [[ ${VIRTUAL_ENV:-} == $_AUTO_UV_VENV ]]; then
    unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT
    (( ${+_AUTO_UV_PYTHONHOME} )) && export PYTHONHOME="$_AUTO_UV_PYTHONHOME"
    (( ${+functions[deactivate]} )) && unfunction deactivate
  fi
  unset _AUTO_UV_VENV _AUTO_UV_PYTHONHOME
}

_auto_uv_activate() {
  # 不接管手动激活的环境，即使它恰好就是项目的 .venv。
  if [[ -n ${VIRTUAL_ENV:-} && $VIRTUAL_ENV != ${_AUTO_UV_VENV:-} ]]; then
    _auto_uv_deactivate
    return 0
  fi
  local dir=$PWD
  while [[ $dir != / ]]; do
    if [[ -f $dir/pyproject.toml && -f $dir/.venv/bin/activate ]] &&
       { [[ -f $dir/uv.lock ]] || command grep -q '^\[tool\.uv' "$dir/pyproject.toml"; }; then
      if [[ ${VIRTUAL_ENV:-} != "$dir/.venv" ]]; then
        _auto_uv_deactivate
        if (( ${+PYTHONHOME} )); then
          export _AUTO_UV_PYTHONHOME="$PYTHONHOME"
          unset PYTHONHOME
        fi
        export VIRTUAL_ENV="$dir/.venv" VIRTUAL_ENV_PROMPT="${dir:t}" _AUTO_UV_VENV="$dir/.venv"
        path=("$VIRTUAL_ENV/bin" $path)
      fi
      deactivate() { _auto_uv_deactivate }
      return 0
    fi
    dir=${dir:h}
  done
  _auto_uv_deactivate
}

add-zsh-hook chpwd _auto_uv_activate
_auto_uv_activate
