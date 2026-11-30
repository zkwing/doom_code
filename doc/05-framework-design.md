# 框架级设计（Skill 结构、触发机制与纪律约束）

> **文档状态**：草案（待细化）
> 本文档用于沉淀四个业务阶段之外的**框架层设计**，包括最终 Skill 的目录形态、加载与触发机制、反偷懒纪律机制以及与 Rule / Subagent 的配合方式。

---

## 一、最终产物形态（待定）

待四阶段文案定稿后，将从 `doc/` 整理并落地为正式的 Antigravity Skill，候选目录结构如下：

```text
<skills-root>/structured-dev/
├── SKILL.md                  # 主入口（保持精简，约 100~200 行，含 frontmatter、铁律、四阶段核心流）
├── references/               # 渐进披露（按需读取，避免常驻占用上下文）
│   ├── phase1-checklist.md   # 需求拆解细则（对象×动作矩阵）
│   ├── phase2-style-guide.md # 风格采集与最小改动评估标准
│   └── phase4-review.md      # 自查清单与审查维度
└── scripts/                  # 可选：自动化验证脚本（lint / test 汇总等）
```

> **生效作用域待选**：
> - 项目级：`.agents/skills/`（随仓库共享）
> - 全局级：`~/.gemini/config/skills/`（本机所有项目通用）

---

## 二、触发与路由机制（参考 Superpowers）

解决“写了 Skill 但 AI 忘记触发”的问题，候选配合方式：

1. **精准 `description`**：在 `SKILL.md` 的 YAML frontmatter 中写明适用任务与触发信号，让 Agent 能通过渐进披露自动识别。
2. **轻量总控 Rule（推荐）**：在 `AGENTS.md` / `GEMINI.md` 中放 5~10 行精简路由规则，强制要求 Agent 在接到功能开发、修改、优化、框架调整需求时先加载本 Skill。
3. **Hook 注入（进阶可选）**：如需更强约束，可通过生命周期 Hook 做会话级引导。

---

## 三、纪律约束机制（防 AI 跳步与找借口）

借鉴 Superpowers 的提示词工程实践，在正式 Skill 中嵌入三层防线：

1. **Iron Laws（铁律）**：不可妥协的红线（汇总自总览及各阶段确认后的硬规则）。
2. **Red Flags（红旗预警词）**：当模型产生“改动很小跳过方案”“应该没问题不用跑测试”“顺便帮用户重构一下”等倾向时触发刹车。
3. **Rationalization Table（借口拦截表）**：针对高频偷懒借口提前写死反驳规则（可在试用过程中持续迭代补充）。

---

## 四、扩展性与协同预留

- **与 Rule 边界**：静态规范（代码风格细则、项目构建命令、禁止 API）放在 `AGENTS.md` / `GEMINI.md`；动态执行流程放在本 Skill。
- **是否拆分独立子 Skill**：后续若 `Phase 4 自查` 或 `Bug 根因排查` 越来越重，可从主 Skill 独立拆分为协同 Skill（如 `systematic-debug`、`code-review`）。
- **Subagent 协作**：大任务时在 Phase 3/4 可选择引入独立 Subagent 执行与交叉审查。

---

## 五、待确认事项

- [ ] 最终生效范围选**项目级**还是**全局级**？
- [ ] 是否配合一份精简的 `AGENTS.md` / `GEMINI.md` 路由规则来保障触发率？
- [ ] 正式 Skill 偏好**单 Skill + `references/` 渐进加载**，还是**多 Skill 接力组合**？
- [ ] 需要哪些专属的“借口拦截表”条款？
