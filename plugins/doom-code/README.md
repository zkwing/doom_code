# Doom Code (`v0.0.1`)

`doom-code` 是一个**跨 Harness** 的结构化编程辅助插件（首批支持 **Antigravity / Claude Code / Cursor / Codex**），以**分层状态机（HSM）**驱动四阶段工程闭环，并在执行过程中实时展示当前所处阶段：

1. **P1 需求拆解（对象 × 动作）**：区分局部功能 / 模块 / 工程框架层；A 类动作（新增/修改/优化/修复）无豁免审核全局影响并反馈确认；B 类动作（重构/框架调整）遵循「本地工程借鉴优先 → 网上方案参考 → 框架差异提醒 → ≤ 5 个候选方案」。
2. **P2 方案拆解（最小改动 + 风格对齐）**：结合 6 级决策阶梯（The Ladder）、安全底线（The Floor）、显式跳过项（Omissions）与 7 项工程代码风格采样，按自适应粒度输出分步方案（分级门禁）。
3. **P3 分步编码**：按序执行单步微循环与检查点，采用分级停顿与轻量 TDD 混合策略；清单之外不动一字，遇阻即停退回修订，同一错误连修 2 次未过强制进入 `BLOCKED` 刹车态。
4. **P4 运行测试与自查**：坚持无新鲜实证不宣称完成，交付前必审 `git diff` 完成规格与风格双轴自查，无现成单测时提供最小可执行验证兜底并如实披露。

---

## 多 Harness 安装指南

> 本目录（`plugins/doom-code/`）为纯净插件包，不含内部设计文档，可直接挂载或复制使用。

### 1. Antigravity

- **全局安装（推荐，所有项目通用）**：将本目录复制到 `~/.gemini/config/plugins/doom-code`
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

- 将本目录作为 Claude Code 插件安装（内置 `.claude-plugin/plugin.json` 与 `skills/doom-code/`）；
- 建议将 `rules/AGENTS.md` 中的精简路由规则引入你的 `CLAUDE.md`（或项目根目录 `CLAUDE.md`），确保每次改代码任务自动触发 `doom-code`。

### 3. Cursor

- 将 `skills/doom-code/` 复制或软链到目标项目的 `.agents/skills/doom-code/`（或 `.cursor/skills/doom-code/`）；
- 将 `rules/AGENTS.md` 内容合入项目根目录的 `AGENTS.md`（或转换为 `.cursor/rules/` 规则文件）。

### 4. Codex

- 将 `skills/doom-code/` 复制或软链到目标项目的 `.agents/skills/doom-code/`（或全局 skills 目录）；
- 将 `rules/AGENTS.md` 内容合入项目或全局 `AGENTS.md`。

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
