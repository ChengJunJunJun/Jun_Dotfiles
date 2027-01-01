# Python：conda 首次使用才初始化；进出 uv 项目自动切换 .venv

conda() {
  local exe hook
  for exe in "${CONDA_EXE:-}" /opt/miniconda3/bin/conda ~/miniconda3/bin/conda ~/anaconda3/bin/conda /opt/conda/bin/conda ''; do
    [[ -n $exe && -x $exe ]] && break
  done
  if [[ -z $exe ]]; then
    print -u2 'Conda not found. Install Miniconda or set CONDA_EXE.'
    return 127
  fi
  hook=$("$exe" shell.zsh hook 2>/dev/null)
  if [[ -n $hook ]]; then
    unfunction conda
    eval "$hook"
    conda "$@"
  else
    "$exe" "$@"
  fi
}

# 只管理自动激活的环境，手动激活的不碰
_auto_uv_deactivate() {
  [[ -n ${_AUTO_UV_VENV:-} ]] || return 0
  path=("${(@)path:#"$_AUTO_UV_VENV/bin"}")
  if [[ ${VIRTUAL_ENV:-} == $_AUTO_UV_VENV ]]; then
    unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT
    (( ${+functions[deactivate]} )) && unfunction deactivate
  fi
  unset _AUTO_UV_VENV
}

_auto_uv_activate() {
  # 已手动激活环境，或已加载 ROS 2 时，不自动切换
  if [[ -n ${ROS_DISTRO:-} || ( -n ${VIRTUAL_ENV:-} && $VIRTUAL_ENV != ${_AUTO_UV_VENV:-} ) ]]; then
    _auto_uv_deactivate
    return 0
  fi
  local dir=$PWD
  while [[ $dir != / ]]; do
    if [[ -f $dir/uv.lock && -f $dir/.venv/bin/activate ]]; then
      if [[ ${VIRTUAL_ENV:-} != "$dir/.venv" ]]; then
        _auto_uv_deactivate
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

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _auto_uv_activate
_auto_uv_activate
