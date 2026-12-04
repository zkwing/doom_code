# doom_code

`doom-code` 跨 Harness 结构化编程辅助插件的源码与设计文档仓库（当前插件版本：`v0.0.1`）。

## 目录结构

```text
doom_code/
├── .claude-plugin/marketplace.json        # Claude Code 原生插件市场索引
├── scripts/
│   ├── sync.ps1                           # Windows 跨宿主幂等安装 / 升级 / 卸载脚本
│   └── sync.sh                            # macOS / Linux 跨宿主幂等安装 / 升级 / 卸载脚本
├── README.md                              # 仓库总说明
├── doc/                                   # 内部设计文档与演进记录（doc-v0.0.x，不进入分发目录）
└── plugins/
    └── doom-code/                         # 纯净的多端插件包（v0.0.1，不含 doc/ 与 scripts/）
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

## 一键安装与版本更新

### 方式 1：跨宿主同步脚本（支持安装 / 无损升级 / 卸载）
```powershell
# Windows (PowerShell)：先预演再安装或升级
.\scripts\sync.ps1 -Target all -DryRun
.\scripts\sync.ps1 -Target antigravity,claude
.\scripts\sync.ps1 -Target claude -Uninstall
```
```bash
# macOS / Linux
./scripts/sync.sh --target all --dry-run
./scripts/sync.sh --target antigravity,claude
./scripts/sync.sh --target claude --uninstall
```
> 路由规则通过 `<!-- doom-code:start vX.Y.Z --> ... <!-- doom-code:end -->` 锚点区块写入，重复执行即可原地升级，不会覆盖你原有的 `CLAUDE.md` / `AGENTS.md` 内容。

### 方式 2：Claude Code 原生插件市场
```text
/plugin marketplace add zkwing/doom_code
/plugin install doom-code@doom-code
# 后续版本更新
/plugin marketplace update doom-code
```

### 方式 3：通用开放 Skill CLI（仅安装 Skill）
```bash
npx skills add zkwing/doom_code -g
# 后续升级
npx skills update
```

## 快速入口

- **各宿主详细安装与使用说明**：[plugins/doom-code/README.md](./plugins/doom-code/README.md)
- **内部设计文档总览**：[doc/00-overview.md](./doc/00-overview.md)
