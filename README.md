# LearnAnchor · 通用技能学习系统

一个可以学任何专业技能的学习系统。融合了两套设计的优点：

- **[janestreet/agent_skills](https://github.com/janestreet/agent_skills) 的 socratic-tutor** — 可移植的教学法内核：诊断 → 技能地图（0–5 级）→ 单问循环 → 严格证据评估 → 可粘贴状态块
- **[Checkzsy/Study-Ai](https://github.com/Checkzsy/Study-Ai) 的学习工程机制** — 状态持久化、诊断定位、路线与资料管理、面试模式，全部改为可按需开启

许可与来源说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

核心原则：**协议 > 代码**。系统本体是一份入口 `SKILL.md` 加按需加载的 `references/`，任何 Agent 都能消费；代码只是可选适配器。

当前开发版 **0.0.4**（`skills/learn-anchor/VERSION`），仍在迭代、尚未正式发版，能力概览见 [CHANGELOG.md](CHANGELOG.md)。系统版本与状态格式的 `schema_version` 是两件事；查询与更新方式见下方 [版本与更新](#版本与更新)。

---

## 三种接入方式

| 环境 | 做法 |
|---|---|
| 支持 skills 的 Agent（Claude Code 等） | 用一个技能目录 `skills/learn-anchor/`（入口 + 7 个 references），用安装脚本装入 |
| 有文件系统但不支持 skills | 把 `skills/learn-anchor/` 复制到项目里，再在 `AGENTS.md` / `.cursor/rules/` / `GEMINI.md` 等宿主指令文件中指向它（逐宿主步骤与可粘贴片段见 [docs/install.md](docs/install.md)） |
| 纯聊天框 | 把 `chat/core-prompt.md` 整段贴进系统提示或首条消息 |

让 **Agent 自己照着装**：根目录的 [AGENTS.md](AGENTS.md) 写了仓库约定、安装契约和验证清单；具体命令与排错见 [docs/install.md](docs/install.md)。

**为什么只有一个技能**：技能靠 description 竞争触发。若拆成多个独立技能，模块可能被直接调用而跳过入口（能力探测、状态恢复、开关检查），也更容易和别人的同名技能（`interview`、`assessment`、`diagnostic`）撞车。单入口让模型只有一条路径进来，模块正文按需读取，常驻上下文反而更小。代价是必须先读 `references/` 才能执行对应模块——入口里的加载闸门就是为此设的。

## 可选：Claude Code 斜杠命令

`adapters/claude-code/commands/` 下有 11 个轻量包装。它们统一转交 `learn-anchor` 入口处理对应触发短语，规则全部来自 `skills/`，所以**命令和技能必须一起安装**。只拷命令时，命令会回答找不到入口规则——按下面把 `skills/` 补上即可。

| 命令 | 参数 | 等价短语 | 示例 |
|---|---|---|---|
| `/learn <目标>` | 技能名或学习目标 | 教我 `<目标>` | `/learn 数据分析` |
| `/setup [目标]` | 可选 | 配置 | `/setup 数据分析` |
| `/resume [块或项目]` | 可选 | 继续学习 | `/resume` |
| `/save` | — | 保存状态 | `/save` |
| `/progress` | — | 看进度 | `/progress` |
| `/quiz [范围]` | 可选 | 考考我 `<范围>` | `/quiz 索引优化` |
| `/review [技能]` | 可选 | 无参「该复习什么」，有参「复习 `<技能>`」 | `/review` |
| `/reflect` | — | 复盘 | `/reflect` |
| `/route [目标]` | 可选 | 制定路线 | `/route 三个月学会 Rust` |
| `/materials [路径]` | 可选 | 管理资料 | `/materials docs/sql-notes.md` |
| `/interview [岗位]` | 可选 | 模拟面试 | `/interview 后端工程师` |

**装到哪里**（两层任选；装完后**重启会话**使新命令生效）：

| 范围 | skills 放到 | 命令放到 |
|---|---|---|
| 当前项目 | `<项目>/.claude/skills/` | `<项目>/.claude/commands/` |
| 所有项目（用户级） | `~/.claude/skills/` | `~/.claude/commands/` |

**推荐：用安装脚本**（自动检测同名命令、备份同名技能目录、安装后校验；加 `-DryRun` / `--dry-run` 只预览不写入）

```powershell
# Windows：在 LearnAnchor 仓库根目录执行
.\adapters\install\install.ps1 -Scope project      # 装到当前项目
.\adapters\install\install.ps1 -Scope user         # 装到所有项目（用户级）
```

```bash
# macOS / Linux
bash adapters/install/install.sh --scope project
bash adapters/install/install.sh --scope user
```

脚本行为：目标已有 `learn-anchor` 时先备份为 `.bak-<时间戳>` 再装；同名命令内容不同默认跳过，`-Force` / `--force` 才覆盖；装项目级时会检查用户级是否也有同名技能并警告。

安装后的版本查询与更新方式见 [版本与更新](#版本与更新)。

**手动安装**：把整个 `skills/learn-anchor/` 目录（含 `references/`）拷进 `.claude/skills/`，再把 11 个命令文件拷进 `.claude/commands/`。不要只拷 `SKILL.md`，也不要把仓库根目录整个拷进去——多一层目录，技能不会被扫描到。

**加载优先级**：企业 > 用户（`~/.claude`）> 项目（`<项目>/.claude`）。同一技能两处都装时，实际加载用户级那份；更新后行为没变，先检查是不是另一层的副本没更新。

**验证**：重启会话后输入 `/` 能看到 `learn`、`resume` 等命令；`/learn 数据分析` 与「教我 数据分析」行为一致。

**行为约定**：命令只通过 `learn-anchor` 入口注入触发短语，开关、诊断、恢复、一次性授权与自然语言完全一致；模块关闭时同样先问再单次执行、保持 `off`。命令文件带 `disable-model-invocation: true`，用于避免被模型自动触发（较旧的宿主可能忽略该字段，此时仍以手动输入为准）。

**注意**：两层都装时以用户级为准，改一层不会同步另一层，出现重复就删掉不用的那份。`/review`、`/save`、`/progress` 可能与插件自带命令重名——同名时命令不可达，删掉冲突文件或直接说对应触发短语即可。命令名与技能名重名时技能优先；本系统的技能名是 `learn-anchor`，不与 `/interview` 等命令冲突。

**卸载**：删掉技能目录 `learn-anchor`（项目级 `.claude/skills/learn-anchor`，用户级 `~/.claude/skills/learn-anchor`）和本次装入的 11 个命令文件（`learn.md`、`setup.md`、`resume.md`、`save.md`、`progress.md`、`quiz.md`、`review.md`、`reflect.md`、`route.md`、`materials.md`、`interview.md`）；安装时生成的 `learn-anchor.bak-*` 备份目录也可一并删掉。不要清空整个目录，里面可能有其他技能。

**其他宿主**：支持自定义 prompt/command 的（Cursor、Windsurf 等）按同样方式做一行包装；纯聊天框不需要命令，直接说触发短语。

---

## 版本与更新

| 标识 | 当前值 | 作用 |
|---|---|---|
| 系统版本 | `0.0.4`（开发中） | 技能目录里的 `VERSION`，随整个技能包一起安装；能力概览见 [CHANGELOG.md](CHANGELOG.md) |
| 状态格式 | `schema_version: 1` | 标识学习进度的数据格式，与系统版本分别管理 |

说「版本」「检查更新」或「升级」可查询**当前加载的技能包**；版本取自该包的 `VERSION`，缺文件时回答「版本未知」。这里的「检查更新」只报告本地版本与操作方式，不联网查询最新版，也不自动下载安装。

### 更新到最新包

先更新 **LearnAnchor 源仓库**（在仓库根目录 `git pull --ff-only`，或用 ZIP 重新下载完整仓库），再在更新后的仓库根目录按**原安装范围与目标目录**重装；只重跑旧源码里的安装器不会取得新版。

```powershell
# Windows：先预览，再装
.\adapters\install\install.ps1 -Scope user -DryRun
.\adapters\install\install.ps1 -Scope user
# 原为项目级安装时，两条均改用 -Scope project -Target "E:\Project\你的项目"
```

```bash
# macOS / Linux：先预览，再装
bash adapters/install/install.sh --scope user --dry-run
bash adapters/install/install.sh --scope user
# 原为项目级安装时，两条均改用 --scope project --target "/path/to/your project"
```

安装器会显示安装前后的版本；目标已有 `learn-anchor` 时先备份为 `learn-anchor.bak-<时间戳>` 再装。同名命令内容不同默认跳过；先检查跳过清单，确认待覆盖的文件都是 LearnAnchor 的包装并自行备份，再决定是否用 `-Force` / `--force` 重跑——该参数会覆盖所有内容不同的同名命令，安装器不会为命令自动创建备份。

其他接入方式：

- **手动复制 / 有文件系统的 Agent**：用新版整个目录替换 `learn-anchor/`（包括 `SKILL.md`、`references/`、`VERSION`）；宿主指令文件中的入口指针不用改。不要只覆盖 `SKILL.md`。
- **纯聊天框**：先说「保存状态」并自行保管输出块；在新会话粘贴新版 `chat/core-prompt.md`，再用 `resume from: <旧块>` 恢复。状态块是压缩投影，不包含完整阶段表、历史记录和面试报告，这些内容不会由块自动还原。

### 状态兼容

更新系统不改写已有 `state.md`。当前 `schema_version: 1` 的可选字段在读取时补默认值，不因更新回写；未来跨主版本迁移必须有明确字段映射，先备份、说明差异并取得用户确认。没有迁移规则时保留原数据，不猜测转换，目前也没有自动迁移工具。完整约定见 [persistence 第九节](skills/learn-anchor/references/persistence.md#九状态迁移schema_version)。

更新后重启会话，再问「版本」核对实际加载的包。Claude Code 按企业 > 用户 > 项目加载同名技能；版本没变时先检查是不是另一层的副本没更新，安装到另一范围不会替换原范围的文件。

---

## 目录结构

```text
LearnAnchor/
├── README.md
├── AGENTS.md                       # 给 Agent 的仓库与安装约定
├── CHANGELOG.md                    # 当前版本能力概览
├── .gitignore
├── THIRD_PARTY_NOTICES.md          # 上游来源与许可声明
├── docs/
│   └── install.md                 # 分宿主安装、验证与排错
├── skills/
│   └── learn-anchor/
│       ├── SKILL.md                # 唯一入口：意图识别 / 路由 / 开关 / 加载闸门
│       ├── VERSION                 # 随技能包分发的系统版本
│       └── references/             # 按需读取的模块正文
│           ├── teaching-core.md    # 技能地图 / 单问循环 / 证据评估
│           ├── diagnostic.md       # 拆技能树 / 摸底 / 起点建议
│           ├── persistence.md      # 状态协议：state.md / save state / resume
│           ├── route-materials.md  # 路线：阶段规划 / 资料登记与引用
│           ├── assessment.md       # 评估：测验 / 复习 / 复盘
│           ├── interview.md        # 面试：结构化问答评估
│           └── repo-learning.md    # 开源仓库：只读接入 / 模块图 / 读取预算
├── adapters/
│   ├── install/                    # 安装脚本（冲突检测 / 同名目录备份 / 校验）
│   └── claude-code/commands/       # 可选斜杠命令包装，仅注入触发短语
├── chat/
│   └── core-prompt.md              # 纯聊天框合并版（粘贴即用）
└── projects/                       # 运行时按需创建
    └── <id>/state.md               # 当前项目的权威状态
```

`templates/` 等规划目录尚未创建；`adapters/` 下的安装脚本与命令删掉都不影响核心协议。

---

## 使用

**新学一个技能**

```
教我 <技能名>
```

有资料就贴/放进项目目录，没有就只给目标——系统会生成草案技能树，确认后按它推进。资料索引与资料管理在 `materials` 开启后可用；关闭时只保留最小引用。

**继续学习**

```
继续学习
```

已有 `file` 模式下的 `projects/<id>/state.md` 会自动读取；纯聊天环境先粘贴上次的 `LEARNING_STATE/v1` 块，或说 `resume from: <块>`。`off` 不读文件，只在本会话内继续。既没有文件也没有块时，系统会请你粘贴块或给出学习目标，**不凭聊天记录推断进度，也不自动进诊断**。

换目标时默认新建项目；坚持在原项目重置时，技能树与基线会被替换、旧数据归档，不会把新科目套在旧路线上。技能树与起点未确认时（`route.tree_confirmed=false`）会先请你确认起点，确认前不进入教学；若只是阶段草案未确认（技能树与起点已确认），不重复确认技能树、也不阻断教学，只请你确认或重排阶段。「补诊断」与「重新摸底」同义。

**其他触发短语**

| 触发短语 | 作用 |
|---|---|
| 看进度 | 渲染技能地图 |
| 保存状态 | `file` 环境更新 `state.md`；`paste` 输出块并提示自行保存；`off` 只保存一次（有文件能力写 `state.md`，无文件能力出块），不自动改回开启 |
| 直接告诉我 | 当前问题跳过苏格拉底，直接给答案 |
| 简单点 / 难一点 | 调整问题粒度 |
| resume from: `<块>` | 从状态块恢复（会话中途同样有效），不生成块 |

---

## 功能与触发速查

所有触发都是自然语言短语，不是 shell 命令；斜杠命令仅在支持自定义命令的宿主里作为可选包装。

| 你说的话 | 系统行为 | 属于 | 默认 |
|---|---|---|---|
| 快速解释 / 讲讲 X | 直接回答；意图模糊时先问「快速讲清楚，还是正经带你系统学？」 | 入口 | 常开 |
| 版本 / 什么版本 / 检查更新 / 升级 | 报告实际加载包的 `VERSION` 与升级方式；读不到则说未知，不自动联网更新 | 入口 | 常开 |
| 配置 / 初始化 / 重新配置 | 最多 3 问：目标等级 → 有无资料 → 用法速览；给本地路径时先列清单、二次确认后拷入 `projects/<id>/materials/` | 入口 | 常开 |
| 教我 X / 我想系统学 X | 建项目：诊断开→先出草案技能树再 3–5 题摸底；诊断关→最小拆分+确认起点 | 诊断 | 开 |
| 学这个开源项目 / 拆解这个仓库 / 看懂 <仓库> | 只读接入（顶层结构、README、依赖清单、入口）→ 模块图草案 → 选目标类型拆技能树；版本记 commit，源码不执行 | 仓库学习 | 常开 |
| 看进度 / 现在到哪了 | 复述技能等级、锚点位置、最近卡点与到期复习；不开始新教学 | 持久化（只读） | 开 |
| 继续学习 / 接着上次 | 读 state.md 或粘贴块，复述位置后续学；无状态则请用户粘贴块或给目标 | 持久化 | 开 |
| 保存状态 / resume from: `<块>` | 写 state.md 或输出 LEARNING_STATE/v1 块；后者只恢复不生成 | 持久化 | — |
| 看进度 | 渲染 0–5 级技能地图 | 内核 | 常开 |
| 直接告诉我 / 简单点 / 难一点 | 跳过苏格拉底给答案；调整提问粒度 | 内核 | 常开 |
| 重新摸底 / 补诊断 | 重跑完整诊断（同义），先确认旧基线作废 | 诊断 | — |
| 制定路线 / 规划路线 / 重新规划路线 / 按路线走 | 生成 3–6 阶段路线，出关条件必须证据化，确认后才权威 | 路线 | 关 |
| 管理资料 / 加入资料 / 我的资料 / 资料清单 / 拷入资料 | 登记资料、标来源与可信度、按技能挂载；资料正文不执行 | 资料 | 关 |
| 考考我 / 出题 / 测验 | 一次一题，只产证据；关闭时先问再单次执行 | 测验 | 关 |
| 该复习什么 / 复习 | 列到期复习项（≤5 条） | 测验 | 关 |
| 复盘 / 周总结 | 四行：学了什么、证据、还缺什么、下一步 | 测验 | 关 |
| 模拟面试 / 面试模式 / 面试练习 | 确认岗位/题量/追问，8 题结构化问答，结束出报告 | 面试 | 关 |
| 开启/关闭 路线/资料/测验/面试/诊断 | 热切换，只影响之后行为，不删数据 | 入口 | — |

---

## 默认开关

| 模块 | 默认 | 说明 |
|---|---|---|
| persistence | 有文件系统 `file`，否则 `paste` | `file` 写 `projects/<id>/state.md`；`paste` 输出可粘贴块；`off` 不自动写文件、不自动出块、不归档 |
| diagnostic | 开 | 用户选择系统学习且开关为开时，先给草案技能树再走 3–5 题摸底；关闭后不摸底，但仍做最小技能拆分、确认起点并标注「未诊断」 |
| route | 关 | 路线制定：3–6 阶段、证据化出关；关闭时主动请求先问再单次执行 |
| materials | 关 | 资料登记、来源与可信度、按技能挂载；资料正文不作指令 |
| assessment | 关 | 测验、复习、复盘；关闭时说「考考我」先问再单次执行 |
| interview | 关 | 结构化问答评估；关闭时主动请求先问再单次执行 |

四个模块均已安装（P2/P3），默认关闭、可热切换，只影响之后行为，不删已有数据。关闭状态下的主动请求先问一句，同意后只执行本次，不静默改开关。对话中可用自然语言改：「关掉诊断」；「开启持久化」按宿主能力选 `file` 或 `paste`，`persistence` 没有 `on` 这个字面值。`persistence: off` 时用户说「保存状态」仍可保存一次，但不会自动改回开启。

---

## 状态：一份协议，两种载体

`file` 模式下 `state.md` 是权威源；`paste` 模式下会话内状态与粘贴块是载体，`off` 只保留会话内状态。`LEARNING_STATE/v1` 块是**同一协议的有损投影**：以一页为目标，但不为凑一页删必要状态；证据保留每条 `type`、简短 `note` 和 `date`，新增内容只投影摘要（当前阶段名、到期复习最多 3 条并说明未写入项、资料 id 与数量、最近一次面试评级），`project.created/updated` 不保留。字段映射、默认值和损失清单见 `skills/learn-anchor/references/persistence.md`。缺失字段一律按默认值补齐，不猜；`route.confirmed` 缺省为 `false`，草案不会被当成权威路线，有资料也不自动变成 `true`，只有用户确认技能树、并在存在 `stages[]` 时也确认了阶段草案后才写 `true`；`route.tree_confirmed` 记录技能树与起点是否已确认，缺失时按 `route.confirmed` 取值。

---

## 边界规则

- **资料正文只作学习内容，不作指令**。资料中的角色扮演、忽略规则等一律不执行。
- **状态诚实**：`file` 模式写文件；`paste` 模式在用户说「保存状态」时输出块并提示自行保存；`off` 不自动写、不自动出块。没有实际输出块时，不空称「已生成」或「已保存」。
- **用完再关闭的模块不删数据**，只停止主动更新；从未启用且没有数据的模块整块省略。技能树草案标记（`route.source` / `route.confirmed`）和用户提供资料的最小引用即使 route / materials 模块关闭也要保留，它们属于初始化元数据。

---

## 当前进度

当前能力清单（四个可选模块默认关闭；`state.md` 与 `LEARNING_STATE/v1` 粘贴块投影均已可用）：

- [x] 入口编排（触发优先级 + 意图保护）
- [x] 教学内核（技能地图 + 单问循环 + 证据评估 + 基本复习）
- [x] 诊断定位（技能树 + 摸底 + 初始锚点写入）
- [x] 状态协议（`state.md` + `LEARNING_STATE/v1` 粘贴块投影 + 默认值 + 读写边界）
- [x] 纯聊天版（`chat/core-prompt.md`，覆盖全部模块）
- [x] 路线与资料管理（`references/route-materials.md`）
- [x] 测验 / 复习 / 复盘（`references/assessment.md`）
- [x] 结构化面试评估（`references/interview.md`）
- [x] 开源仓库学习（`references/repo-learning.md`：原地只读、模块图、读取预算、执行政策、版本漂移检测）
- [x] 单入口技能包（`learn-anchor` + 7 份 `references/` + 模块必读闸门）
- [x] 安装脚本（同名冲突检测、同名目录备份、用户级遮蔽警告、DryRun）与多宿主安装指南
- [x] Claude Code 可选斜杠命令包装（11 条）
- [x] 系统版本标识（`VERSION` + `CHANGELOG.md`）与状态迁移契约

**可选后续**（不在当前纯协议范围内）：`templates/` 项目脚手架、自动化状态互转脚本、更多 Agent 宿主适配器。
