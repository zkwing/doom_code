# 框架级设计（插件结构、跨端适配与纪律约束）

> **文档状态**：已定稿（分层状态机规范见独立文档 [06-state-machine.md](./06-state-machine.md)）
>
> 本文档沉淀四个业务阶段之外的**框架层设计**，明确 `doom-code` 如何组织目录、适配多款 AI 编程宿主（Harness）、保障稳定触发，并建立防跳步的纪律防线。

---

## 一、命名、跨端适配与目录结构

### 1. 插件与 Skill 命名
- 统一命名为 **`doom-code`**（与仓库名 `doom_code` 保持一致）。

### 2. 跨 Harness 目标与多端策略（策略 A：零构建统一包）
- **首批支持宿主**：**Antigravity**、**Claude Code**、**Cursor**、**Codex**。
- **两条核心原则**：
  1. **核心唯一、宿主无关**：在 `plugins/doom-code/` 下只维护一份开放标准 `skills/doom-code/` 与通用路由规则，不写死任何单一宿主的专属工具名或语法，一处修改四端生效。
  2. **文档与产物隔离**：内部设计文档留在 `doc/`，不进入对外分发的插件目录。

| 目标 Harness | 插件 / Skill 挂载方式 | 触发路由方式 |
| :--- | :--- | :--- |
| **Antigravity** | `plugin.json` + `skills/doom-code/`（Windows 推荐实体复制安装） | 插件内 `rules/AGENTS.md` 随插件一键启停 |
| **Claude Code** | `.claude-plugin/plugin.json` + `skills/doom-code/` | 引入 `rules/AGENTS.md` 到 `CLAUDE.md`（或配启动引导） |
| **Cursor** | 挂载 `skills/doom-code/` 到 `.agents/skills/` 或 `.cursor/skills/` | 复用 `rules/AGENTS.md`（或映射为 `.cursor/rules/`） |
| **Codex** | 挂载 `skills/doom-code/` 到 `.agents/skills/` 或全局 skills 目录 | 直接复用 `rules/AGENTS.md` |

### 3. 仓库布局与渐进加载形态（方案 1：单主 Skill + `references/`）
- **主入口极简**：`skills/doom-code/SKILL.md` 控制在 ~60–100 行，只放触发描述、五条全局铁律、状态横幅、违规信号、借口拦截表与四阶段索引；
- **细则按需读取**：状态机规范与四阶段执行手册拆入 `references/`，走到对应阶段再按需加载，既保证跨阶段顺畅跳转，又避免一次性占用过多上下文；
- **后续拆分预留**：若某项专项能力（如深度排错或独立 PR 审查）日后足够复杂，再拆分为协同子 Skill。

```text
doom_code/                                  # Git 仓库根目录
├── .claude-plugin/
│   └── marketplace.json                    # Claude Code 原生插件市场索引
├── scripts/
│   ├── sync.ps1                            # Windows 跨宿主幂等安装 / 升级 / 卸载脚本
│   └── sync.sh                             # macOS / Linux 跨宿主幂等安装 / 升级 / 卸载脚本
├── README.md                               # 仓库总说明
├── doc/                                    # 内部设计文档（doc-v0.0.x，不随插件分发）
└── plugins/
    └── doom-code/                          # 纯净的多端插件包（不含 doc/ 与 scripts/）
        ├── plugin.json                     # Antigravity 插件清单（version: "0.0.1"）
        ├── .claude-plugin/
        │   └── plugin.json                 # Claude Code 插件清单
        ├── README.md                       # 四端安装与使用说明
        ├── rules/
        │   └── AGENTS.md                   # 通用精简路由规则
        └── skills/
            └── doom-code/                  # 宿主无关的核心 Skill
                ├── SKILL.md                # 主入口（总控流程 + 铁律 + 违规信号/借口拦截）
                └── references/
                    ├── state-machine.md    # 分层状态机、跃迁守卫与进度展示规范
                    ├── phase1-requirements.md  # 对象分层、A/B 动作规则与输出卡片
                    ├── phase2-plan.md          # 决策阶梯、边界审核、7 项风格与分步卡片
                    ├── phase3-coding.md        # 单步微循环、分级停顿、轻量 TDD 与回退
                    └── phase4-verify.md        # 实证验证、无测兜底、交付自查与汇报卡片
```

---

## 二、触发与路由机制（双保险）

为避免“装了 Skill 却经常忘触发”，采用 **Skill 自述 + 精简路由规则** 双保险：

1. **Skill 自身 `description`**：在 `SKILL.md` 的 YAML frontmatter 中写清触发边界——凡涉及代码新增、修改、优化、修复、重构或框架调整，动笔前必须先加载本 Skill。
2. **配套常驻路由 `rules/AGENTS.md`**：5~8 行极简规则，随插件同步启停：
   > 接到任何代码改动任务时，必须先加载并严格遵守 `doom-code` 的四阶段状态机流程，严禁跳过 Phase 1 门禁直接改代码；纯问答或只读探索保持在 `IDLE`，不进入流程。
3. **职责边界清晰**：
   - **业务项目自身的 `AGENTS.md` / `GEMINI.md`**：管项目静态约束（技术栈、构建/测试命令、禁止 API）；
   - **本插件的 `rules/AGENTS.md`**：只做极简路由引导，禁用插件即自动撤回、零残留；
   - **`skills/doom-code/`**：承载动态的四阶段开发流程与门禁纪律。

---

## 三、纪律约束机制（防跳步与反偷懒）

借鉴 Superpowers 的防偷懒实践，在 `SKILL.md` 顶部内置三层防线：

### 1. 违规信号（触发即刹车）
当出现以下偷懒倾向或措辞时，必须立即刹车并回到对应阶段：
- “只改一行 / 很简单，跳过全局影响确认直接改吧”
- “业界标准做法就是 XXX”（未先排查本地工程已有设计）
- “顺便把旁边这段旧代码也重构或格式化一下”
- “这里抽个通用基类以后扩展方便”（未满 3 次重复提前抽象）
- “应该没问题 / 刚看过逻辑肯定对”（未跑命令就宣称完成）

### 2. 专属借口拦截表

| 常见偷懒借口 | 对应阶段 | 强制纠偏 |
| :--- | :---: | :--- |
| “只是改一行小 Bug，不用停下来确认全局影响” | Phase 1 | A 类改动**无豁免**，必须审核全局影响并等用户确认 |
| “网上这个架构方案很成熟，直接采用吧” | Phase 1 | B 类动作必须**先查本地借鉴**，再参考网上，且附**框架差异提醒**与 ≤5 个候选方案 |
| “按常规最佳实践写就行，不用看周边风格” | Phase 2 | 必须点名本地参照样本并对齐 7 项工程风格 |
| “顺手抽一层通用封装更优雅” | Phase 2 | 违背决策阶梯，未重复 3 次禁止提前抽象，多余想法写入「刻意不动」 |
| “方案漏了个文件，我顺手一起改了吧” | Phase 3 | 清单之外不动一字；需扩大范围必须立即停下退回 Phase 2 / Phase 1 |
| “Linter 过了 / 改得很小，应该没问题” | Phase 4 | 无最后一次改码后的最新实测证据禁止宣称完成，交付前必查 `git diff` |

---

## 四、版本管理与后续扩展预留

- **双轨版本号与跨端升级保障**：
  - `doc/` 设计文档以 `doc-v0.0.x` 记录每次修订；
  - 正式插件版本保持 `v0.0.1`，每次发版须同步保持 `plugins/doom-code/plugin.json`、`plugins/doom-code/.claude-plugin/plugin.json` 与仓库根 `.claude-plugin/marketplace.json` 三处版本号一致（`sync.ps1` / `sync.sh` 运行前自动校验）；
  - 跨宿主升级支持三条通道：Claude Code 原生 `/plugin marketplace update`、`npx skills update`、以及 `scripts/sync.ps1` / `sync.sh`（路由规则通过 `<!-- doom-code:start vX.Y.Z --> ... <!-- doom-code:end -->` 锚点无损原地替换，卸载零残留）。
- **后续版本待办（`v0.1.0+`，`v0.0.1` 暂不纳入）**：
  - [ ] **跨 Harness 可视化状态机进度小插件（重点）**：
    - 目标效果：参考 `ponytail v5.3` Band 形态，提供常驻状态条（当前父/子状态、Step 与 retry 计数）及只读快捷按钮（`Details` 详情 / `Board` 本地看板），不开放手动跳改状态；
    - 统一状态源：会话状态落盘至 `~/.doom-code/sessions/<id>.json`；
    - 驱动路线待定：优先评估「微型状态机 MCP Server（兼做跃迁硬校验 + 自带 MCP App UI）」对比「各宿主 Hooks 解析文本横幅」；
    - 四端 UI 适配：Claude Code（输入框上方 Band，后续可对标本地 `ponytail` 接入协议 + CLI `statusLine`）、Antigravity（MCP App 右侧常驻 `aux_pane`）、Cursor（MCP App 内联卡片）、Codex（CLI `statusLine`），辅以通用本地 Web Board。
  - [ ] **大型 B 类重构子代理协作**：引入 Subagent 隔离执行与交叉审查；
  - [ ] **自动化验证脚本**：按需沉淀项目级校验脚本（`scripts/`）；
  - [ ] **协同子 Skill 拆分**：视复杂度拆出深度 Bug 排错或独立 PR 审查子 Skill；
  - [ ] **扩展更多宿主**：按需增加 Gemini CLI、OpenCode 等 Harness 适配。

---

## 五、确认清单（已全部完成）

- [x] **插件命名**：`doom-code`
- [x] **产物隔离**：内部 `doc/` 与对外插件目录 `plugins/doom-code/` 彻底分离
- [x] **首批支持宿主**：Antigravity + Claude Code + Cursor + Codex（核心唯一、宿主无关）
- [x] **多端打包策略**：策略 A（零构建统一纯净目录 + 多端薄适配清单）
- [x] **Skill 内部结构**：方案 1（精简主 `SKILL.md` + `references/` 按阶段渐进加载）
- [x] **触发与纪律防线**：双保险触发路由 + 5 条违规信号 + 6 条借口拦截表
- [x] **分层状态机规范**：已在独立文档 [06-state-machine.md](./06-state-machine.md) 全部定稿
