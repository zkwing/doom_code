# doom_code

`doom-code` 跨 Harness 结构化编程辅助插件的源码与设计文档仓库（当前插件版本：`v0.0.1`）。

## 目录结构

```text
doom_code/
├── README.md                              # 仓库总说明
├── doc/                                   # 内部设计文档与演进记录（doc-v0.0.x，不进入分发目录）
└── plugins/
    └── doom-code/                         # 纯净的多端插件包（v0.0.1，不含 doc/）
        ├── plugin.json                    # Antigravity 清单
        ├── .claude-plugin/plugin.json     # Claude Code 清单
        ├── README.md                      # 多 Harness 安装与使用说明
        ├── rules/AGENTS.md                # 通用精简路由规则
        └── skills/doom-code/              # 100% 宿主无关的核心 Skill
            ├── SKILL.md
            └── references/
                ├── state-machine.md
                ├── phase1-requirements.md
                ├── phase2-plan.md
                ├── phase3-coding.md
                └── phase4-verify.md
```

## 快速入口

- **安装与使用（Antigravity / Claude Code / Cursor / Codex）**：[plugins/doom-code/README.md](./plugins/doom-code/README.md)
- **内部设计文档总览**：[doc/00-overview.md](./doc/00-overview.md)
