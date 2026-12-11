# 变更记录

版本号写在 `skills/learn-anchor/VERSION`，安装器会读取并打印；状态数据另有独立的 `schema_version`（当前为 `1`），两者不混用。

项目仍在迭代，尚未正式发版；下面是当前版本的能力概览。

## 0.0.4（当前开发版）

- **修复仓库学习的路由缺口**：恢复/继续学习时，状态含 `project.repo` 会加载 `references/repo-learning.md` 做版本漂移检测，不重做接入。
- **修复建项目与锚点时机**：仓库学习先按新项目流程建项目（配置可跳过）；`skills[].anchor` 在技能树确认后由 repo-learning 回写，diagnostic 不写 anchor。
- **统一副本路径口径**：`materials[].local` 一律记相对 `projects/<id>/` 的 `materials/<名>`；恢复时副本不存在则清空 `local` 并回退 `location`，纯聊天视为未验证位置。
- **补边界说明**：粘贴块覆盖文件会丢弃未投影字段（`local`、`project.repo`、`skills[].anchor`）；URL 输入只读本地、clone 需单独授权；纯聊天块无 `revision` 时不做漂移检测。

## 0.0.3

- **开源仓库学习**：新增 `references/repo-learning.md`——原地只读接入（不 clone、不下载）、模块图 `project.repo`、两图分离（仓库事实 vs 技能树）、按目标类型（会用 / 懂原理 / 参与贡献）调整、读取顺序与预算（每轮 ≤5 文件 / 约 50 KB）、执行政策（能力不等于授权）、版本漂移检测。
- **状态可选项**：新增 `project.repo`、`skills[].anchor`、`materials[].ref`（commit / tag / 下载日期），旧状态缺失时按缺省读取；粘贴块 `material=` 增补 `local`，恢复后副本位置不再丢失。
- **资料模块**：新增「代码仓库」小节——默认原地引用不整仓拷入，确需拷入时按子目录并跳过 `.git/`、依赖与构建产物。

## 0.0.2

- **首次配置流程**：新建项目时先问三件事——目标与目标等级、有没有现成资料、用法速览；一次一问，可「跳过配置」直接开始。
- **资料拷入工作目录**：用户给出本地路径时先列清单（名称、数量、总大小），二次确认后复制到 `projects/<id>/materials/`，原件不动；`location` 记原路径、`local` 记副本相对路径，副本是唯一读取源。没有文件能力时只登记并明说未拷贝。
- 新增 `/setup` 命令（共 11 条），与「配置」触发短语等价。

## 0.0.1

- **学习内核**：诊断定位（4–10 个子技能、0–5 级技能地图）、单问循环、证据化评级（至少两次独立证据，讲解过不算升级，5 级需 `teach_back` 与边界情况）。
- **状态持久化**：`state.md` 三区块（CORE / OPTIONAL / SESSION）与 `LEARNING_STATE/v1` 粘贴块共用一套字段；支持 `file` / `paste` / `off` 三种模式，没有写文件能力时不谎称已保存。
- **入口编排**：触发优先级（显式命令 > 本会话已开始的流程 > 明确意图 > 默认陪学）、意图保护、开关热切换、模块加载闸门（执行模块前必须读取对应 `references/`）。
- **可选模块**（默认关闭）：路线与资料、测验 / 复习 / 复盘、结构化面试；关闭时的主动请求先问再单次执行，不静默改开关。
- **单入口技能包**：`skills/learn-anchor/SKILL.md` + 6 份 `references/`，模块正文按需读取，避免与 `interview`、`assessment` 等同名技能撞车。
- **安装与分发**：`adapters/install/install.ps1`、`install.sh`（同名冲突检测、同名目录备份、用户级遮蔽警告、`DryRun`、装后校验、版本显示）；Claude Code 斜杠命令包装；`AGENTS.md` 与 `docs/install.md` 面向任意 Agent 的安装契约。
- **纯聊天版**：`chat/core-prompt.md` 粘贴即用，覆盖全部模块。
- **可见进度**：反馈带「第 N 条独立证据，还差 M 条」；`看进度` 列出每个技能的证据条数、类型与日期，以及 `updated`，并对 ≥14 天无新证据的技能直接提示停滞。
- **首次诊断顺序**：先出草案技能树（只列主题名，标「待确认」），再摸底 3–5 题，草案不泄露题目答案。
- **状态可靠与多项目**：写前留 `state.prev.md`、写完回读确认；`projects/` 相对当前工作目录；多项目未指定时列清单让用户选；并发按 `position.updated` 询问。
- **版本与状态迁移**：系统版本标识 `VERSION`，状态格式 `schema_version`，跨主版本迁移规则见 `references/persistence.md` 第九节。
