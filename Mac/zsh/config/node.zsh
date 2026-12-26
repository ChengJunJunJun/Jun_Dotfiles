# 只为常见的 default=node 和精确版本走快速路径。复杂别名交给 nvm，
# 不缓存解析结果：安装新版本、修改 default 后，新终端立即生效。
[[ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ]] || return 0

() {
  local version bin root dir
  local -a candidates
  # 逐个目录找 PATH 里排第一的 node，判断是否来自 nvm（例如从父 shell 继承了 PATH）。
  # 不用 ${commands[node]}：访问 $commands 会把整个 PATH 建成哈希表，约 4ms。
  for dir in $path; do
    [[ -x $dir/node ]] || continue
    [[ $dir == "$NVM_DIR"/versions/node/*/bin ]] && bin=$dir
    break
  done
  if [[ -n $bin ]]; then
    :
  elif [[ -r "$NVM_DIR/alias/default" && -z ${NVM_ONLY:-} ]]; then
    version=$(<"$NVM_DIR/alias/default")
    case $version in
      node|stable)
        # 按数字降序，不让 alpha/rc 版本覆盖稳定版。
        candidates=("$NVM_DIR"/versions/node/v<->.<->.<->/bin/node(N-*nOn[1]))
        bin=${candidates[1]:h} ;;
      v<->.<->.<->|<->.<->.<->) bin="$NVM_DIR/versions/node/v${version#v}/bin" ;;
    esac
  fi

  if [[ -n $bin && $bin != . && -x $bin/node && -s "$NVM_DIR/nvm.sh" ]]; then
    root=${bin:h}
    export NVM_BIN="$bin" NVM_INC="$root/include/node"
    path=("$bin" $path)
    [[ :${MANPATH:-}: == *":$root/share/man:"* ]] || export MANPATH="$root/share/man:${MANPATH:-}"
    # Homebrew 包装脚本不一定传递 --no-use，直接用 nvm 的标准入口。
    nvm() {
      local proxy=$functions[nvm]
      source "$NVM_DIR/nvm.sh" --no-use || return $?
      [[ $functions[nvm] != "$proxy" ]] || return 1
      nvm "$@"
    }
  else
    source "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
  fi
  _prepend_cli_paths
}

if [[ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ]]; then
  zdefer 'source "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"'
fi
