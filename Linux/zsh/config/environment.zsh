# 环境变量与 PATH

typeset -gU path PATH
path=("$HOME/.grok/bin"(N-/) "$HOME/.local/bin"(N-/) "$HOME/bin"(N-/) /opt/nvim-linux-*/bin(N-/) $path)
export PATH

export LANG="${LANG:-C.UTF-8}"
# macOS 的 ssh 会带来 Linux 不认识的 LC_CTYPE=UTF-8
[[ ${LC_CTYPE:-} == UTF-8 ]] && unset LC_CTYPE

# 编辑器：装了什么用什么
for _ed in nvim vim nano; do
  (( ${+commands[$_ed]} )) && { export EDITOR=$_ed VISUAL=$_ed; break }
done
unset _ed

export LS_COLORS='di=1;34:ln=1;35:so=1;32:pi=1;33:ex=1;31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43:or=31;1:mi=31;1'

# 仓库根目录的本地密钥（已在 .gitignore）
if [[ -r "$DOTFILES_ROOT/.env" ]]; then
  set -a; source "$DOTFILES_ROOT/.env"; set +a
fi
