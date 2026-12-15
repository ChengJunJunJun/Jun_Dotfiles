# macOS 的 /etc/zprofile 先运行 path_helper，再设置自定义优先级。
source "${${(%):-%N}:A:h}/config/path.zsh"
