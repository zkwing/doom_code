# Doom Code (`v0.0.1`)

`doom-code` 是一个**跨 Harness** 的结构化编程辅助插件（首批支持 **Antigravity / Claude Code / Cursor / Codex**），以**分层状态机（HSM）**驱动四阶段工程闭环，并在执行过程中实时展示当前所处阶段：

1. **P1 需求拆解（对象 × 动作）**：区分局部功能 / 模块 / 工程框架层；A 类动作（新增/修改/优化/修复）无豁免审核全局影响并反馈确认；B 类动作（重构/框架调整）遵循「本地工程借鉴优先 → 网上方案参考 → 框架差异提醒 → ≤ 5 个候选方案」。
2. **P2 方案拆解（最小改动 + 风格对齐）**：结合 6 级决策阶梯、安全边界、刻意不动项与 7 项工程代码风格采样，按自适应粒度输出分步方案（分级门禁）。
3. **P3 分步编码**：按序执行单步微循环与检查点，采用分级停顿与轻量 TDD 混合策略；清单之外不动一字，遇阻即停退回修订，同一错误连修 2 次未过强制进入 `BLOCKED` 刹车态。
4. **P4 运行测试与交付自查**：坚持无最新实测证据不宣称完成，交付前必审 `git diff` 完成「范围 + 质量」交付自查，无现成单测时提供最小可执行验证兜底并如实披露。

---

## 多 Harness 安装与更新指南

> 本目录（`plugins/doom-code/`）为纯净插件包，不含内部设计文档与脚本，可直接复制或通过仓库同步脚本安装与升级。

### 通用推荐：仓库同步脚本（一键安装 / 升级 / 卸载）

在 `doom_code` 仓库根目录执行（同步前自动校验版本号一致性，路由规则按注释锚点无损更新）：

```powershell
# Windows (PowerShell)
.\scripts\sync.ps1 -Target all -DryRun              # 先预演
.\scripts\sync.ps1 -Target antigravity,claude       # 安装或升级指定宿主
.\scripts\sync.ps1 -Target claude -Uninstall        # 卸载（保留你原有 CLAUDE.md 内容）
```
```bash
# macOS / Linux
./scripts/sync.sh --target all --dry-run
./scripts/sync.sh --target antigravity,claude
./scripts/sync.sh --target claude --uninstall
```

### 通用开放 Skill CLI（四端仅安装 / 升级 Skill）

```bash
npx skills add zkwing/doom_code -g
npx skills update
```

### 1. Antigravity

- **全局安装 / 更新（推荐，所有项目通用）**：将本目录复制到 `~/.gemini/config/plugins/doom-code`（或运行 `sync.ps1 -Target antigravity`）
  ```powershell
  # Windows (PowerShell) - 推荐使用复制安装（Windows NTFS Junction 目录联接不会被 Antigravity 插件扫描器识别）
  New-Item -ItemType Directory -Force "$HOME\.gemini\config\plugins"
  Copy-Item -Recurse -Force ".\plugins\doom-code" "$HOME\.gemini\config\plugins\doom-code"
  ```
  ```bash
  # macOS / Linux
  mkdir -p ~/.gemini/config/plugins
  cp -r /path/to/doom_code/plugins/doom-code ~/.gemini/config/plugins/doom-code
  ```
- **项目级安装**：将本目录复制到目标项目的 `.agents/plugins/doom-code/`。
- **启停管理**：在 Antigravity 的 **Customizations / Plugins** 页面可一键开关，`rules/AGENTS.md` 与 `skills/doom-code/` 同步生效或撤回。

### 2. Claude Code

- **原生插件市场安装与升级**（依赖仓库根 `.claude-plugin/marketplace.json`）：
  ```text
  /plugin marketplace add zkwing/doom_code
  /plugin install doom-code@doom-code
  # 后续升级
  /plugin marketplace update doom-code
  ```
- **本机全局 Skill + 路由安装**：运行 `.\scripts\sync.ps1 -Target claude`（或手动复制 `skills/doom-code/` 至 `~/.claude/skills/doom-code/`，并将 `rules/AGENTS.md` 引入 `~/.claude/CLAUDE.md`）。

### 3. Cursor

- 运行 `.\scripts\sync.ps1 -Target cursor`（或 `npx skills add zkwing/doom_code -a cursor -g`）；
- 若手动安装，将 `skills/doom-code/` 复制到 `~/.cursor/skills/doom-code/` 或项目 `.agents/skills/doom-code/`，并将 `rules/AGENTS.md` 合入 `AGENTS.md`（或映射为 `.cursor/rules/`）。

### 4. Codex

- 运行 `.\scripts\sync.ps1 -Target codex`（或 `npx skills add zkwing/doom_code -a codex -g`）；
- 若手动安装，将 `skills/doom-code/` 复制到 `~/.codex/skills/doom-code/` 或项目 `.agents/skills/doom-code/`，并将 `rules/AGENTS.md` 合入全局或项目 `AGENTS.md`。

---

## 状态横幅风格切换

执行期间默认每轮顶部输出**风格 1（紧凑进度条版）**：

```text
📍 [doom-code] P2 方案拆解 ▸ P2.4 等待确认 | [✓ P1] → [▶ P2] → [○ P3] → [○ P4]
```

如需同时显示对象层级与动作类型，可在对话中告知切换为**风格 2（上下文版）**：

```text
📍 [doom-code] P2 方案拆解 ▸ P2.4 等待确认 | L2·A类修改 | [✓ P1] → [▶ P2] → [○ P3] → [○ P4]
```
