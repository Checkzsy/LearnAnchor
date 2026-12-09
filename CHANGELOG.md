# 变更记录

版本号写在 `skills/learn-anchor/VERSION`，安装器会读取并打印；状态数据另有独立的 `schema_version`（当前为 `1`），两者不混用。

## 0.3.0 — 2026-12-09

- **单入口重构**：7 个独立技能合并为 `skills/learn-anchor/SKILL.md` + 6 份 `references/`。模块不再各自参与触发竞争，也不会与 `interview`、`assessment` 等同名技能撞车。
- 入口新增**模块加载闸门**与 references 路径解析：执行模块前必须读取对应文件，读不到就降级，不凭记忆伪造规则。
- 新增 `adapters/install/install.ps1`、`install.sh`：同名技能备份、命令冲突跳过、用户级遮蔽警告、`DryRun`、装后校验、版本显示。
- 新增 `AGENTS.md` 与 `docs/install.md`：面向任意 Agent 的安装契约、分宿主接入步骤、验证与排错。
- 新增状态迁移章节与系统版本标识（本版本起）。

## 0.2.0 — 2026-12-09

- 新增可选模块：路线与资料（`route` / `materials`）、测验复习复盘（`assessment`）、模拟面试（`interview`），默认关闭。
- 新增 10 条 Claude Code 斜杠命令包装。
- 状态字段扩展：`route.stages[]`、`materials[]`、`session.next_review[]`、`assessment.history`、`interview.last`，均为可选，旧状态继续可读。
- 状态规则补充：`route.tree_confirmed` 区分「技能树未确认」与「仅阶段草案未确认」（缺失时回退 `route.confirmed`）。

## 0.1.0 — 2026-12-09

- 首个可用版本：入口编排、教学内核、诊断定位、状态持久化（`file` / `paste` / `off`）、纯聊天合并提示词。
