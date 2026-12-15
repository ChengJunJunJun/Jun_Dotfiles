# =============================================================================
# XDG / Homebrew / PATH —— .zprofile 与 .zshrc 共用，全内建实现，零子进程
# =============================================================================

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

# 只检查自定义目录。按字面去重，保留 Homebrew 软链和继承的路径。
typeset -gU path PATH

# 等价于 eval "$(brew shellenv)"，但不 fork（brew shellenv 实测 14ms）。
# 这段刻意不做「已初始化就跳过」：macOS 的 /etc/zprofile 会跑 path_helper
# 把系统目录重排到最前面，必须在它之后再前置一次 Homebrew 才有优先级。
# 前置本身幂等（typeset -U 会把重复项移到最前而非追加），只有 INFOPATH
# 是累加式的，单独判重。
for _pd in /opt/homebrew /usr/local; do
  [[ -x "$_pd/bin/brew" ]] || continue
  export HOMEBREW_PREFIX="$_pd" HOMEBREW_CELLAR="$_pd/Cellar" HOMEBREW_REPOSITORY="$_pd"
  [[ ":${INFOPATH:-}:" == *":$_pd/share/info:"* ]] ||
    export INFOPATH="$_pd/share/info${INFOPATH:+:$INFOPATH}"
  path=("$_pd/bin" "$_pd/sbin" $path)
  break
done

path=(
  "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/ffmpeg-full/bin"(N-/)
  /Library/TeX/texbin(N-/)
  "$HOMEBREW_PREFIX/opt/rustup/bin"(N-/)
  "$HOME/.docker/bin"(N-/)
  "$HOME/.grok/bin"(N-/)
  "${(@)path:#${HOMEBREW_PREFIX}/opt/node/bin}"
)
path=("${(@)path:#${HOMEBREW_PREFIX}/opt/node@*/bin}")
unset _pd

# 安装器原本在入口末尾添加的路径，优先级高于 Node。
_prepend_cli_paths() {
  path=("$HOME/.opencode/bin"(N-/) "$HOME/.qoder-cn/entry"(N-/) "$HOME/.local/bin"(N-/) $path)
}
_prepend_cli_paths
export PATH
