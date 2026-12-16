# AI 工具配置

管理本机 AI 工具配置时，以 `~/Jun_Dotfiles/Mac/ai_agent/` 为源目录。
通用指令维护在 `shared/AGENTS.md`，各工具专属设置放在对应子目录。
自定义共享技能放在 `shared/skills/<技能名>/SKILL.md`，新增后运行 `zsh ~/Jun_Dotfiles/Mac/ai_agent/install.zsh`。
保留应用管理的技能来源和现有软链接；遇到同名冲突时先询问，不覆盖实体目录。
