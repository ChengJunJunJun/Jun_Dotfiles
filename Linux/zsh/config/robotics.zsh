# 机器人仿真：只在装了对应软件的机器上定义

# 启动 Isaac Sim（在子 shell 里激活环境，不影响当前终端）
[[ -d ~/.venvs/isaacsim ]] && isim() {
  ( source ~/.venvs/isaacsim/bin/activate && isaacsim "$@" )
}

# 进入 Isaac Lab
[[ -d ~/Robotics/IsaacLab ]] && alias lab='cd ~/Robotics/IsaacLab'

# 打开 MuJoCo：mj 或 mj 模型.xml
[[ -d ~/.venvs/mujoco ]] && mj() {
  ~/.venvs/mujoco/bin/python -m mujoco.viewer ${1:+--mjcf="$1"}
}

# 在当前终端加载 ROS 2 及自己的工作空间
[[ -r /opt/ros/jazzy/setup.zsh ]] && ros() {
  if [[ -n ${VIRTUAL_ENV:-} ]]; then
    print -u2 "当前在 Python 环境 ${VIRTUAL_ENV} 中，请换一个终端再运行 ros。"
    return 1
  fi
  source /opt/ros/jazzy/setup.zsh
  local ws=~/Robotics/ROS2/ws/install/setup.zsh
  [[ -r $ws ]] && source $ws
  print "ROS 2 ${ROS_DISTRO} 已加载"
}
