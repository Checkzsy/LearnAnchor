# 变更记录

版本号写在 `skills/learn-anchor/VERSION`，安装器会读取并打印；状态数据另有独立的 `schema_version`（当前为 `1`），两者不混用。

项目仍在迭代，尚未正式发版；下面是当前版本的能力概览。

## 0.0.1（当前开发版）

- **学习内核**：诊断定位（4–10 个子技能、0–5 级技能地图）、单问循环、证据化评级（至少两次独立证据，讲解过不算升级，5 级需 `teach_back` 与边界情况）。
- **状态持久化**：`state.md` 三区块（CORE / OPTIONAL / SESSION）与 `LEARNING_STATE/v1` 粘贴块共用一套字段；支持 `file` / `paste` / `off` 三种模式，没有写文件能力时不谎称已保存。
- **入口编排**：触发优先级（显式命令 > 本会话已开始的流程 > 明确意图 > 默认陪学）、意图保护、开关热切换、模块加载闸门（执行模块前必须读取对应 `references/`）。
- **可选模块**（默认关闭）：路线与资料、测验 / 复习 / 复盘、结构化面试；关闭时的主动请求先问再单次执行，不静默改开关。
- **单入口技能包**：`skills/learn-anchor/SKILL.md` + 6 份 `references/`，模块正文按需读取，避免与 `interview`、`assessment` 等同名技能撞车。
- **安装与分发**：`adapters/install/install.ps1`、`install.sh`（同名冲突检测、同名目录备份、用户级遮蔽警告、`DryRun`、装后校验、版本显示）；10 条 Claude Code 斜杠命令；`AGENTS.md` 与 `docs/install.md` 面向任意 Agent 的安装契约。
- **纯聊天版**：`chat/core-prompt.md` 粘贴即用，覆盖全部模块。
- **可见进度**：反馈带「第 N 条独立证据，还差 M 条」；`看进度` 列出每个技能的证据条数、类型与日期，以及 `updated`，并对 ≥14 天无新证据的技能直接提示停滞。
- **首次诊断顺序**：先出草案技能树（只列主题名，标「待确认」），再摸底 3–5 题，草案不泄露题目答案。
- **状态可靠与多项目**：写前留 `state.prev.md`、写完回读确认；`projects/` 相对当前工作目录；多项目未指定时列清单让用户选；并发按 `position.updated` 询问。
- **版本与状态迁移**：系统版本标识 `VERSION`，状态格式 `schema_version`，跨主版本迁移规则见 `references/persistence.md` 第九节。
