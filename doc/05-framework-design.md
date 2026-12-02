# 框架级设计（Skill 结构、触发机制与纪律约束）

> **文档状态**：已定稿（跨 Harness 策略 A 已确认；分层状态机规范见独立文档 [06-state-machine.md](./06-state-machine.md)）
> 本文档用于沉淀四个业务阶段之外的**框架层设计**，决定最终如何把 `doc/` 中的四阶段定稿内容打包落地为可稳定触发、不占冗余上下文、防偷懒的正式 Skill（`v0.0.1`）。

---

## 一、Skill 命名、作用域与目录形态（待确认）

### 1. Skill 命名（已确认）
- **`doom-code`**（与仓库名 `doom_code` 对齐）

### 2. 跨 Harness 目标矩阵与分发形态

#### （1）首批支持的目标 Harness（已确认）
- **Antigravity**
- **Claude Code**
- **Cursor**
- **Codex**

> **跨 Harness 核心原则**：永远保持 **1 份 Harness 无关的核心 `skills/doom-code/` 唯一真相源**（纯开放标准 `SKILL.md` + `references/`，不写死任何单一平台专属工具名或专属语法）；`doc/` 内部设计文档与对外发布目录彻底隔离。

#### （2）多端打包与分发形态（已确认：策略 A / 零构建统一纯净目录 + 薄适配清单）
在 `plugins/doom-code/` 下维护**唯一一份** 100% Harness 无关的核心 `skills/doom-code/` 与通用路由规则，外层并存极轻量的多端清单文件，改一次核心四端同时生效，零构建脚本且与内部 `doc/` 彻底隔离：

| 目标 Harness | 入口清单 / 挂载方式 | 触发路由方式 |
| :--- | :--- | :--- |
| **Antigravity** | `plugin.json` + `skills/doom-code/` | 插件内 `rules/AGENTS.md` 自动随插件启停 |
| **Claude Code** | `.claude-plugin/plugin.json` + `skills/doom-code/` | `AGENTS.md` / `CLAUDE.md` 引用或可选 `SessionStart` 引导 |
| **Cursor** | 挂载 `skills/doom-code/` 到 `.agents/skills/` 或 `.cursor/skills/` | 复用 `rules/AGENTS.md`（或按需映射 `.cursor/rules/`） |
| **Codex** | 挂载 `skills/doom-code/` 到 `.agents/skills/` 或全局 skills 目录 | 直接复用 `rules/AGENTS.md` |

```text
doom_code/                              # Git 仓库根目录
├── README.md                           # 仓库总说明
├── doc/                                # 内部设计文档（doc-v0.0.x，不进入插件分发目录）
└── plugins/
    └── doom-code/                      # ← 纯净的多端插件包（不含 doc/）
        ├── plugin.json                 # Antigravity 清单（version: "0.0.1"）
        ├── .claude-plugin/
        │   └── plugin.json             # Claude Code 清单
        ├── README.md                   # 四端安装与使用说明
        ├── rules/
        │   └── AGENTS.md               # 通用精简路由规则
        └── skills/
            └── doom-code/              # 100% Harness 无关的核心 Skill
                ├── SKILL.md
                └── references/
                    ├── state-machine.md
                    ├── phase1-requirements.md
                    ├── phase2-plan.md
                    ├── phase3-coding.md
                    └── phase4-verify.md
```

### 3. `skills/` 内部组织形态（已确认：方案 1 / 单主 Skill + `references/` 渐进披露）

- 主文件 `skills/doom-code/SKILL.md` 保持精简（~120~180 行，放 Frontmatter、全局铁律、红旗/借口拦截表、四阶段总控与门禁）；
- 四个阶段的详细规则与输出卡片模板拆到 `references/`，走到对应阶段按需读取，兼顾跨阶段顺畅跳转与低上下文占用；
- 未来若某个专项能力（如独立 Code Review / 深度 Debug）足够重，再按需拆出协同子 Skill。

```text
skills/doom-code/
├── SKILL.md                       # 主入口（总控流程 + 核心铁律 + 借口拦截）
└── references/
    ├── phase1-requirements.md     # 对象分层、A/B 动作规则、输出卡片
    ├── phase2-plan.md             # 6 级决策阶梯、Floor、7 项风格维度、输出卡片
    ├── phase3-coding.md           # 微循环、分级停顿、轻量 TDD、回退规则
    └── phase4-verify.md           # 实证验证、无测兜底、双轴自查、汇报卡片
```

---

## 二、触发与路由机制（已确认：双保险）

解决“写了 Skill 但 AI 忘记触发”的问题，采用双保险机制：

1. **保险 1：精准 `description`（Skill 自身）**：在 `skills/doom-code/SKILL.md` 的 YAML frontmatter 中明确写出适用场景（新增/修改/优化/修复/重构/框架调整代码时必须先加载本 Skill）。
2. **保险 2：插件内置 `rules/AGENTS.md`（常驻路由规则）**：随 Plugin 自动启停的 5~8 行精简路由规则，强制要求 Agent 接到任何代码改动任务时先加载 `doom-code` 并从 Phase 1 起步：
   > 接到任何代码新增、修改、优化、修复、重构或框架调整任务时，**必须先读取并严格遵守 `doom-code` 的四阶段流程**，禁止跳过 Phase 1 门禁直接改代码。
3. **Rule 与 Skill 职责边界**：
   - 业务项目自身的 `AGENTS.md` / `GEMINI.md`：放**项目静态约束**（技术栈、构建/测试命令、禁止 API）；
   - 本插件的 `rules/AGENTS.md`：仅放**极简路由触发规则**（禁用插件即自动撤回，零残留）；
   - `skills/doom-code/`：放**动态四阶段开发流程与门禁纪律**。

---

## 三、纪律约束机制（已确认：铁律 + 红旗 + 借口拦截表）

借鉴 Superpowers，针对已定稿的 Phase 1–4 规则，在 `SKILL.md` 顶部嵌入三层防偷懒防线：

### 1. 红旗预警（Red Flags）
当模型脑中出现以下念头或输出出现以下信号词时，**强制刹车回到流程**：
- “改动只有一行 / 很简单，跳过影响确认直接改了吧”
- “业界标准做法就是 XXX”（未先查本地工程借鉴）
- “顺便把旁边这段旧代码也重构/格式化一下”
- “这里抽个通用基类以后扩展方便”（未满 3 次重复提前抽象）
- “应该没问题 / probably works / 刚看过逻辑肯定对”（未跑命令宣称完成）

### 2. 专属借口拦截表（Rationalization Table）

| AI 常见偷懒借口 | 对应阶段 | 现实反驳（强制纠偏） |
| :--- | :---: | :--- |
| “只是改一行小 Bug，不用停下来确认全局影响” | Phase 1 | A 类改动**无豁免**，必须完成全局影响审核并等待用户确认 |
| “网上这个架构方案很成熟，直接采用吧” | Phase 1 | B 类动作必须**先查本地工程借鉴**，再参考网上，且必须附**框架差异提醒**与 ≤5 个备选方案 |
| “我按常规最佳实践写，不用看周边文件风格” | Phase 2 | 必须点名列出本地参照样本文件并对齐 7 项工程风格 |
| “顺手抽一层通用封装更优雅” | Phase 2 | 违背 6 级决策阶梯，未重复 3 次禁止提前抽象，多余想法写入 Omissions |
| “方案里漏了个文件，我顺手一起改了吧” | Phase 3 | 清单之外不动一字；需扩范围必须立即停下退回 Phase 2 / Phase 1 |
| “Linter 通过了 / 改得很小，应该没问题” | Phase 4 | 无最后一次改码后的新鲜运行证据，禁止宣称完成；必须亲自查 `git diff` |

---

## 四、版本管理与后续扩展预留

- **版本分离（已确立）**：
  - `doc/` 设计文档使用 `doc-v0.0.x` 记录修订；
  - 正式 Skill / Plugin 产物（`plugin.json`）从 `v0.0.1` 起步，仅在正式发布/迭代插件产物时递增。
- **未来版本扩展点**（`v0.0.1` 暂不纳入）：
  - 大型 B 类重构引入 Subagent 隔离执行与交叉审查；
  - 沉淀项目级自动化验证脚本（`scripts/`）；
  - 视复杂度将 `Bug 根因深度排查` 或 `独立 PR Code Review` 拆为协同子 Skill；
  - 按需补充跨平台适配清单（如 Claude Code / Cursor）。

---

## 五、确认清单

- [x] **Skill 命名**：确认采用 `doom-code`
- [x] **隔离原则**：确认内部 `doc/` 与对外插件发布目录彻底分离
- [x] **首批支持 Harness**：确认首批支持 **Antigravity + Claude Code + Cursor + Codex**（坚持核心 `SKILL.md` 唯一真相源、不绑定单一宿主专属工具）
- [x] **多端打包策略**：确认采用「策略 A：零构建统一纯净目录 `plugins/doom-code/` + 多端薄适配清单」
- [x] **`skills/` 内部组织形态**：确认采用「方案 1：单主 `SKILL.md` + `references/` 按阶段渐进加载」
- [x] **触发路由与纪律机制**：确认采纳双保险触发路由 + 定制版 5 条红旗词 + 6 条借口拦截表
- [ ] **分层状态机规范**：独立拆分至 [06-state-machine.md](./06-state-machine.md) 进行细化与确认
