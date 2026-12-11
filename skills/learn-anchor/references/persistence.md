# 状态协议 v1

## 一、唯一状态源

| 环境 | 状态载体 | 地位 |
|---|---|---|
| `persistence: file` | `projects/<id>/state.md` | 权威源 |
| `persistence: paste`（纯聊天默认） | `LEARNING_STATE/v1` 可粘贴块（模板见第三节） | 同一协议的**有损投影** |

对话历史不是跨会话状态源——不能依赖「模型记得上次说过什么」。同一会话**只用一份当前状态**，不把文件和块各自推进。`persistence: off` 时只在本会话内更新，不自动写文件或输出块。

**同时出现时**（已有 state.md，用户又粘贴了块）：本次恢复以**粘贴块为准**，先比较两边 `position.updated`；文件更新则提醒「文件里的进度更晚，用哪个？」并等用户选择。不做自动合并（自动互转脚本不在当前范围）。以块为准会丢弃块未投影的字段（`local`、`project.repo`、`skills[].anchor` 等），替换前先提示用户。

`projects/` 相对**当前工作目录**（你运行 Agent 的项目目录）；技能装在用户级时进度仍存在项目里，不在 `~/.claude/` 下。

**并发**：两个会话同时改同一项目时不做合并；恢复时若文件里的 `position.updated` 晚于本会话上次读到的 `updated`，先问「另一个会话更新过，用文件里的还是保留当前会话的？」再写。

---

## 二、state.md 结构

三个 marker 区块。恢复时只读 `CORE` + `OPTIONAL` + 最近一条 `SESSION`：

```markdown
<!-- STATE:CORE_START -->
schema_version / project / config / capabilities / position / skills
<!-- STATE:CORE_END -->

<!-- STATE:OPTIONAL_START -->
route / materials / diagnostic / assessment / interview
<!-- STATE:OPTIONAL_END -->

<!-- STATE:SESSION_START -->
session（最近一次）
<!-- STATE:SESSION_END -->
```

字段定义（YAML）：

```yaml
schema_version: 1
project:
  id: <slug>
  goal: <一句话目标>
  target_level: 4          # 新技能的默认目标
  created: <YYYY-MM-DD>
  updated: <YYYY-MM-DD>
  repo:                    # 可选：学习代码仓库时才有
    location: <仓库根目录>
    revision: <commit / tag，可空>
    modules: [{ id, path, role, entry }]   # 模块图；无仓库时缺省
config:
  persistence: file | paste | off
  diagnostic: on | off
  route: on | off          # 默认 off；P2 已安装
  materials: on | off      # 默认 off；P2 已安装
  assessment: on | off     # 默认 off；P3 已安装
  interview: on | off      # 默认 off；P3 已安装
capabilities:
  filesystem: yes | no
  code_execution: yes | no
  web_access: yes | no
position:
  current_skill: <技能 id>
  current_step: <当前在做什么>
  current_stage: <阶段 id 或空>        # 当前路线阶段指针的唯一写入口
  current_stage_name: <阶段名或空>     # 仅显示；缺失回退 route.current_stage_name
  status: learning | paused | completed
  next_action: <下一步动作>
  updated: <YYYY-MM-DD>
skills:
  - id: <slug>
    name: <名称>
    parent: <父技能 id 或 null>
    level: 0-5
    target: 4               # 覆盖 project.target_level；缺省继承
    type: concept | procedure | tool | case | debug | evaluate | transfer | articulation
    acceptance: <验收标准>   # 标准验收可省，按 type 推导（见下表）
    anchor: <模块 id 或 file:line，可空>   # 源码锚点；见 references/repo-learning.md
    evidence: [{ type: <证据类型>, note: <任务、作答及有无提示的简短摘要>, date: <YYYY-MM-DD 或 null> }]
    gaps: [<未掌握点>]
route:
  source: provided | generated | mixed | agent-generated | student-confirmed
  confirmed: true | false   # 未确认为 true 前，一律当草案
  tree_confirmed: true | false  # 技能树与起点已确认；生成 / 重排阶段不改它
  current_stage: <阶段 id>  # 可空
  current_stage_name: <阶段名>  # 仅显示；缺失时回退 current_stage
  stages: [{ id, name, goal, skills: [<技能 id>], exit_criteria, status: pending|active|done|skipped }]
materials:
  - { id, name, location, local, ref, type: book|course|doc|code|video|null,
      role: primary|supplementary|practice,
      covers: [<技能 id>],
      origin: user-provided|agent-generated|externally-verified|student-confirmed,
      verified: true|false,
      status: unread|in-use|done }
diagnostic:
  completed: true | false
  skipped: true | false      # 尚未完成诊断的项目被主动跳过；completed=true 时保持 false
  baseline: <一句话基线>
  unresolved: [<未探明项>]
session:
  last_summary: <上次学完到哪>
  misconceptions: [<误区>]
  next_review: [{ skill: <技能 id>, due: <YYYY-MM-DD>, type: <证据类型> }]
assessment:
  history: [{ date, skill, type: quiz|review|recap, result: pass|partial|fail|skipped, note }]
interview:
  last: { date, role, questions, scores: [{ skill, rating: 强|中|弱, note }], gaps: [] }
```

标准验收（`acceptance` 省略时按 `type` 取）：

| type | 验收 |
|---|---|
| concept | 能用自己的话解释并举例 |
| procedure | 能按步骤完成并说明每步作用 |
| tool | 能独立操作并排错 |
| case | 能给出判断和依据 |
| debug | 能定位并修复 |
| evaluate | 能判断好坏并说理由 |
| transfer | 能用到没见过的新场景 |
| articulation | 能结构化讲清楚并回应追问 |

### 默认值（字段缺失时使用，不要猜）

| 字段 | 默认 |
|---|---|
| `schema_version` | 1 |
| `project.target_level` | 4 |
| `project.repo` | 缺省（非仓库学习）；`modules` 缺失为空列表 |
| `skills[].target` | 继承 `project.target_level` |
| `skills[].level` | 0 |
| `skills[].type` | concept；块中只用上表的英文规范值 |
| `skills[].parent` | null；不按 id 前缀猜父子关系 |
| `skills[].acceptance` | 按 `type` 的标准验收 |
| `skills[].anchor` | null（不挂源码锚点） |
| `skills[].evidence / gaps` | 空列表 |
| `position.status` | learning |
| `position.updated` | 当天；初始化或恢复缺失时置为当天，不声称是原日期 |
| `config.persistence` | 有文件系统 → file；否则 paste；新项目先沿用本会话已明确的开关 |
| `config.diagnostic` | on |
| `config.route / materials / assessment / interview` | off |
| `route.source` | generated（旧值；新生成的 agent 路线写 agent-generated） |
| `route.confirmed` | **false**（有资料也不自动确认） |
| `route.tree_confirmed` | **false**；字段缺失时按 `route.confirmed` 取值（旧状态没有该字段） |
| `position.current_stage / current_stage_name` | 阶段指针的唯一写入口；缺失时回退只读的 `route.current_stage / current_stage_name` 一次并迁移过去，两者都缺为空，不按阶段顺序或名称推断 |
| `route.current_stage / current_stage_name` | 旧状态兼容字段，只读；新写入一律用 `position.current_stage / current_stage_name` |
| `route.stages` | 空列表；旧 `status=passed` 按 `done` 读，旧 `acceptance` 按 `exit_criteria` 读 |
| `materials[].type` | null（未知，不猜） |
| `materials[].role / origin / verified / status` | primary / user-provided / false / unread |
| `materials[].local` | null（未拷入工作目录；只写相对 `projects/<id>/` 的副本路径） |
| `materials[].ref` | null（无版本锚点；仓库类资料记 commit / tag / 下载日期） |
| `materials[].covers` | 空列表 |
| `assessment.history` | 空列表；只保留最近 20 条 |
| `session.next_review` | 空列表；旧单日期按一条 `{skill: 未知, due: 日期, type: recall}` 读，不按证据日期猜 |
| `interview.last` | null；只保留最近一次 |
| `diagnostic.completed / skipped` | false / false |
| `diagnostic.baseline / session.last_summary` | 空文本 |
| `diagnostic.unresolved / session.misconceptions` | 空列表 |

缺少 `project.id/goal` 或技能 `id/name` 等定位信息时，先请用户补充，不虚构。`position` 的缺失锚点同样不猜。证据类型只用 `recall / explain / apply / build / debug / transfer / teach_back`；缺少任务摘要或日期的旧证据可以保留，但不作为新升级的依据，也不因此降低已存等级。

### 省略规则

- **从未启用且没有数据**的模块：整块省略，不写空结构。
- **用过之后被关闭**的模块：**保留已有数据，只停止该模块的主动更新**；重开不重新初始化。
- **P1 初始化元数据例外**：`route.source/confirmed` 和用户提供资料的最小条目即使对应模块从未开启也要保留。它们用于标记技能树草案与资料来源，不代表启用了路线或资料管理模块；确认技能树时按 references/diagnostic.md（诊断关闭时按 SKILL.md「新项目按诊断开关分流」一节）写 `route.tree_confirmed=true`，`route.confirmed` 仅在无阶段草案或阶段草案一并确认时为 `true`。

---

## 三、save state 块（可粘贴投影）

块是 state.md 的有损投影，以一页为目标，**不为压缩而截断必要状态**。模板中的占位符要替换成真实值，`config` 必须写当前完整开关，不能固定重置诊断：

```
LEARNING_STATE/v1
project=<id> goal=<目标> target=<级>
config=persistence:<file|paste|off>,diagnostic:<on|off>,route:<on|off>,materials:<on|off>,assessment:<on|off>,interview:<on|off>
position=<技能id>|<步骤>|status=<learning|paused|completed>|next=<下一步>|updated=<YYYY-MM-DD>
skill=<id>|<name>|<type>|<级>/<目标>|parent=<父id或null>|ev=<证据type>~<note>~<date>;<证据type>~<note>~<date>|gap=<缺口>;<缺口>|accept=<非标准验收>
route=<当前阶段名，可空>|source=<provided|generated|mixed|agent-generated|student-confirmed>|confirmed=<yes|no>|tree=<yes|no>
materials=<数量>|<资料id>;<资料id>
material=<id>|<name>|<role>|<origin>|<yes|no>|location=<路径、URL或贴入位置>|local=<副本相对路径或空>
diag=<yes|no|skipped>|baseline=<一句话>|unresolved=<未探明项>;<未探明项>
mis=<误区>;<误区>
last=<上次摘要>
next_review=<技能id>~<YYYY-MM-DD>~<type>;<技能id>~<YYYY-MM-DD>~<type>
interview=<YYYY-MM-DD>|<岗位或场景>|<技能id~强/中/弱>;<技能id~强/中/弱>
END_LEARNING_STATE
```

映射与损失（恢复时按此还原，不臆造）：

| state.md 字段 | 块中位置 | 说明 |
|---|---|---|
| `project.id/goal/target_level` | `project=` | 保留；`created/updated` 不写，恢复时沿用现有文件或置为当天，不声称是原日期 |
| `config.*` | `config=` | 完整保留实际值；file 在无文件能力的宿主降为 paste 并说明，off 不自动开启 |
| `capabilities` | 不写 | 恢复时重新探测 |
| `position.*` | `position=` | 锚点字段（`current_skill/current_step/status/next_action/updated`）完整保留；`current_stage/current_stage_name` 按下 `route=` 行仅名称有损投影 |
| `skills[].id/name/type/level/target/parent` | `skill=` / `parent=` | 完整保留；父 id 显式记录，不按前缀推断 |
| `skills[].evidence` | `ev=` | 每条保留 type、简短 note、date；note 要区分任务、作答和有无提示，以判断独立性 |
| `skills[].gaps` | `gap=` | 保留列表 |
| `skills[].acceptance` | `accept=` | 仅非标准验收必写；标准验收按 `type` 推导 |
| `position.current_stage/current_stage_name + route.source/confirmed/tree_confirmed` | `route=` | 只投影当前阶段名与来源、确认状态；缺失 `tree=` 时按 `confirmed` 取值；完整 `route.stages` 与阶段 id 不写。恢复后 `position.current_stage` 为空、只显示阶段名，**不按名称猜阶段 id**；route 开启时按技能地图顺序继续并说明阶段未随块保存 |
| `materials` | `materials=` / `material=` | `materials=` 只写数量与全部 id；`material=` 保留 P1 最小引用 id/name/role/origin/verified/location/local |
| `materials[].type/covers/status/ref` | 不写 | 恢复后按默认值，不推断覆盖关系与版本锚点；`local` 随 `material=` 保存 |
| `project.repo` / `skills[].anchor` | 不写 | 模块图与源码锚点有损；恢复后按缺省处理，不重建模块图 |
| `diagnostic.completed/skipped/baseline/unresolved` | `diag=` | yes → true/false；no → false/false；skipped → false/true；后两项保留 |
| `session.misconceptions/last_summary` | `mis=` / `last=` | 保留 |
| `session.next_review[]` | `next_review=` | 最多投影 3 条 `{skill,due,type}`，按到期排序；不写完整排程；超过 3 条时在块旁说明还有未写入的复习项不会随块保存 |
| `assessment.history` | 不写 | 恢复后为空；不能由摘要重建历史 |
| `interview.last` | `interview=` | 只投影最近一次的日期、岗位与逐技能评级；问题、note、gaps 不写 |

规则（纯聊天合并版使用同一规则）：
- 每个技能、每条资料各一行，`materials=` 另占一行；`|` 分字段，`;` 分列表，证据与复习条目内用 `~` 分字段；`config` 用 `,` 分开关、`:` 分键值，项目行用空格分键值。
- **只编码叶子值，不编码结构分隔符**：值中的 `%` `|` `;` `=` `,` `~` 空格、换行、回车、制表符依次用 `%25` `%7C` `%3B` `%3D` `%2C` `%7E` `%20` `%0A` `%0D` `%09`。先处理 `%`，恢复时先分结构，再对值解码一次，不能二次解码。
- `type` 使用第二节英文规范值；`parent=null` 表示顶层，缺失也默认 null。`verified` / `confirmed` 的 yes/no 映射 true/false，缺失为 false；有资料不代表已确认技能树。
- `ev` 中同一问题的重复作答不算两份独立证据，即使日期不同。只有 type 的旧条目、或缺 note/date 的条目保留为未知详情，**不计入新升级**；不降低已存等级，也不从类型猜作答内容。日期未知用 null。
- `next_review=` 最多 3 条，按 due 升序，超过 3 条时必须说明其余到期项未随块保存（恢复后不会自动补回）；旧版裸日期按一条 `{skill: 未知, due: 日期, type: recall}` 恢复。`interview=` 只投影最近一次评级，不写问题与 note；恢复后不能把评级当掌握证据。
- `materials=` 的数量与 id 必须和 `material=` 行一致；两者冲突时以 `material=` 行为准并保留数量提示，不静默丢资料。
- 缺失字段使用第二节默认值；无数据的可选字段可省略。已使用后关闭的模块仍保留数据；`route.source/confirmed/tree_confirmed` 与资料最小引用即使从未开启对应模块也不得省掉。

---

## 四、恢复（resume from:）

- `resume from: <块>` 是**解析并恢复**的入口，不是生成状态块的命令；用户说「保存状态」时才生成块。
- 宽松解析：未知字段忽略；缺失字段按第二节默认值补齐，**不推断**。
- 恢复出的 `config` 按实际值使用：`persistence:off` 保持关闭，`diagnostic:off` 保持关闭，不重置成 on。`persistence:off` 下恢复只在本会话生效，不自动写回文件。
- 恢复 `diagnostic.completed=false, skipped=true`：沿用未诊断路径，不重跑诊断。恢复 `completed=false, skipped=false` 且 `diagnostic:off`：不补做诊断，按 `references/diagnostic.md` §1.5 做最小拆分并标 `skipped=true`，不因「无基线」拒绝路由。`completed=true` 的项目不再进入诊断；用户说「重新摸底」或「补诊断」（同义）时，先确认是否忽略旧基线，再明确开始一次新诊断，不因重开开关而自动重测。
- 恢复后按 `route.tree_confirmed` 分流（字段缺失时取 `route.confirmed` 的值）：`false`（含 `skipped=true` 的最小拆分草案）→ 先展示技能树草案与建议起点并请求确认，**确认前不进入教学**；用户确认后写 `route.tree_confirmed=true`（无阶段草案时同时写 `route.confirmed=true`）再续学；有未确认阶段草案时另行请用户确认阶段。`true` 且 `route.confirmed=false`（仅阶段草案未确认）→ 不重复确认技能树、不阻断教学，按技能地图顺序继续（见 references/teaching-core.md），只请用户确认或重新规划阶段（见 references/route-materials.md）。
- **块中没有 `route=` 行时**：`diag=yes` 视为 `confirmed=true`（P1 已完成诊断的旧块），`diag=skipped` 或缺失才视为 `false`；不要因默认值 false 把所有旧块困在确认循环。块不携带 `route.stages` 属于已知有损，**不因缺阶段而重建路线或重新确认技能树**；route 为 on 但阶段缺失时，按技能地图顺序选下一技能并说明「路线阶段未随块保存」。
- 「继续学习」但既无状态文件也无粘贴块：请用户粘贴状态块或给出学习目标；**不凭对话历史推断进度，不自动进入诊断**。
- `capabilities` 恢复后重新探测；文件能力缺失时把 `persistence:file` 降为 `paste` 并说明，不空称已持久化。
- 恢复后有文件能力且 `materials[].local` 非空、但副本不存在：清空 `local`、回退用 `location`，说明「副本未找到」；纯聊天把 `local` 当未验证位置，不据此声称读过。
- `schema_version` 主版本不兼容 → 要求用户重新生成。
- 恢复后先复述一句：「上次在 X，下一步 Y，继续？」此条只做陈述；教学问题放在用户确认后的下一条消息，**不在同一消息里再追问一个问题**。
- **不重跑诊断**，除非用户明确要求，或学习目标已改变且诊断开启；诊断关闭时目标改变只重做最小拆分。

---

## 五、读写边界

| 模块 | 读取 | 只允许写入 |
|---|---|---|
| persistence | 全部 | `project` / `config` / `capabilities` 初始化、全部字段的落盘与格式转换 |
| diagnostic | goal、materials、skills、project.target_level | `diagnostic`、初始 `skills`（含 `target` / `acceptance` / `parent`）、`route.source/confirmed/tree_confirmed`（草案标记：初始 `false`；确认技能树写 `tree_confirmed=true`，`confirmed` 仅在无阶段草案或草案一并确认时为 `true`）、`position.current_skill/current_step/next_action/status/updated`、`materials` 条目 |
| repo-learning | project.repo、materials、skills、position | `project.repo`（`location/revision/modules`）、`skills[].anchor`；不写等级、证据、诊断、`config` 或 `route`；登记仓库资料时按 references/route-materials.md 写 `materials` |
| teaching-core | position、skills、route、session、project | `skills` 的 level/target/evidence/gaps、`project.target_level`、`position.current_skill/current_step/status/next_action/updated`、`session.next_review`、`session.last_summary`；**不写** `route.stages`、`assessment.history`、`interview.last` |
| route-materials（P2） | goal、skills、route、position、materials | `route.source/confirmed/stages`、`position.current_stage/current_stage_name`、`materials`、`skills[].materials`；`route.tree_confirmed` 仅在字段缺失时按当时的 `confirmed` 补写一次，之后不改；用户确认阶段草案只写 `confirmed=true`、不写 `route.current_stage`、不改等级、证据、诊断或 config |
| assessment（P3） | skills、gaps、route、session | `assessment.history`、`session.next_review`（含覆盖）、重置归档（仅 `file` 模式，按本文件执行）；等级变更按 references/teaching-core.md |
| interview（P3） | project、skills、gaps、position、session | 仅 `interview.last`；逐技能表现作为**候选证据**按 references/teaching-core.md 判定并写入 `skills[].evidence`（note 标注表达表现，不新增 `articulation` 证据类型）；不直接写 evidence/level、不写 assessment.history |

面试报告获用户同意后只并入**当前状态**：`persistence: off` 时仍不得自动写文件或出块，也不等同于用户说了「保存状态」；只有实际写出块或写入 `state.md` 后，才能说这次结果可跨会话恢复。

**新建项目**：`persistence: file` 时按本文件初始化 `projects/<id>/state.md` 骨架（`project` / `config` / `capabilities` 空位），再按 references/diagnostic.md 补 `diagnostic` / `skills` / 锚点；`paste` / `off` 时只在会话内建立同样的骨架，不创建文件、不写归档。

**目标变化重置**：用户的新目标与 `project.goal` 不同时，默认**新建项目**（新 `project.id`），旧项目原样保留。用户坚持在原项目重置时：

1. `diagnostic:on` 先确认旧基线作废；`off` 直接重做最小拆分。
2. **替换** `skills`（不与旧树合并）、`diagnostic`（`completed` / `skipped` / `baseline` / `unresolved` 全部重写）、`position` 锚点（含清空 `current_stage` / `current_stage_name`）；`route.source` 按新目标来源重写、`route.confirmed=false`、`route.tree_confirmed=false`、`route.stages=[]`；删除旧 `route.current_stage` / `route.current_stage_name`，避免被缺失回退迁移；清空 `session.next_review`；更新 `project.goal` 与 `project.target_level`。
3. 保留 `materials` 中仍适用的条目，不适用的移除，并同步删掉 `skills[].materials` 里指向已移除资料的引用、以及 `materials[].covers` 中指向已移除技能的引用。
4. 旧 `route.stages[]`、`session.next_review`、`assessment.history`、`interview.last` 与旧 `skills` 一并归档或清空，**不得留到新技能树上**；`skills[].anchor` 随树替换清空，仍是同一仓库时保留 `project.repo.location/revision` 并由 references/repo-learning.md 重新核对模块图，换了仓库则整块 `project.repo` 重写；旧数据在 `file` 模式下先归档到 `projects/<id>/archive/<旧 updated>/`，`paste` / `off` 在重置前提示用户自行保存旧块。
5. 「重新摸底」不换目标时：同样重新拆分并**替换** `skills` 整树与 `diagnostic`（不保留旧树条目、不与旧树合并）后，置 `route.confirmed=false`、`route.tree_confirmed=false`、清空 `route.stages`、`route.current_stage` / `route.current_stage_name`、`position.current_stage` / `position.current_stage_name`、`session.next_review`、`assessment.history`、`interview.last`、`session.last_summary` / `misconceptions`，并清理 `skills[].materials` 与 `materials[].covers` 中指向已移除技能/资料的引用；`project.goal` 不变；清空 `skills[].anchor`（`project.repo` 保留，由 references/repo-learning.md 重新核对模块图）；重置前先请用户确认丢弃旧 `skills` 与基线。

---

## 六、开关语义

| 开关 | 正式取值 | 默认 | 说明 |
|---|---|---|---|
| persistence | `file` / `paste` / `off` | 有文件系统 → `file`，否则 `paste` | 用户说「开持久化」时按宿主能力选 `file` 或 `paste`，不把 `on` 当字面值。`file` 每轮结束增量更新 state.md；`paste` 每轮结束更新会话内状态并可用「保存状态」导出块；`off` 不自动写文件、不自动生成或归档状态块，但用户显式说「保存状态」时可保存一次，保存不自动改回开启 |
| diagnostic | `on` / `off` | `on` | off 但未诊断的项目：跳过 3–5 题摸底，仍做最小目标拆分、按技能 `type` 的标准验收写入、标注「未诊断」并请用户确认起点。自报等级不作为掌握证据，初始等级**只写 0 或 1**，2 级及以上必须由后续教学证据产生。写 `diagnostic.skipped=true`、`completed=false`。已完成的诊断关闭后保留 `completed=true` 与基线，数据不删 |
| route | `on` / `off` | `off` | 路线管理；关闭时主动请求先问再单次执行 |
| materials | `on` / `off` | `off` | 资料管理；关闭时主动请求先问再单次执行 |
| assessment | `on` / `off` | `off` | 测验、复习、复盘；关闭时说「考考我」先问再单次执行 |
| interview | `on` / `off` | `off` | 结构化问答评估；关闭时主动请求先问再单次执行 |

**四个模块均已安装，默认关闭，可热切换。** 只有明确的开启命令才把开关写成 on；关闭状态下的主动请求先问一句，同意后只执行本次，不静默改开关。`config` 导出的是真实取值，不固定重置 diagnostic。

关闭模块时保留数据，只停止该模块的主动更新；从未启用且没有数据的模块整块省略。`route.source/confirmed` 草案标记与用户提供资料的最小引用即使对应模块关闭也保留。

**关闭当下的开关**（`persistence` 本身除外）在 `paste` / `file` 模式下可在本轮收尾按新开关写一次，否则下次恢复会读回旧值；此后再无自动写入。`persistence: off` 下任何开关变化都不自动出块或写盘，只在本会话生效；`persistence` 本身关到 `off` 时也不自动出块，需要保留开关变化就由用户说「保存状态」显式保存一次。若宿主没有文件能力，`persistence` 只能为 `paste` 或 `off`，恢复从粘贴块进行。

---

## 七、降级与诚实

- **无文件系统且 `persistence: paste`** → 用户说「保存状态」时输出块，并说「**状态块已生成，请自行保存**」；**不得声称已持久化**。只有在实际输出块后才能这么说，未输出时不得空称已生成。`off` 时不自动出块。
- **`persistence: file`** → 每轮结束更新 `state.md`，**只写增量，不重写整份**；`save state` 时更新文件，可选附打印块。
- **写入可靠性（`file`）** → 写前把当前 `state.md` 整体复制为 `state.prev.md`（单文件覆盖，不累积；首次创建无旧文件时跳过）；写完回读一次，确认三个 marker 区块完整、`position.updated` 已是当天；读不回或写失败就明说「这次没写成功」并输出可粘贴块兜底，不得声称已保存。
- **`persistence: paste`** → 更新本会话内状态；用户说「保存状态」时输出块并提示自行保存。
- **`persistence: off`** → 不自动写盘、不自动出块、不归档；用户显式说「保存状态」时可保存一次：有文件能力时只写本次状态，无文件能力时输出块；保存不自动改回开启。
- **入口初始化与收尾同受开关约束**：`off` 时新项目只在会话内建立骨架，不创建 `state.md`、不写 `sessions/` 归档、不声称已建立文件；`file` 时才创建，`paste` / `off` 不创建。
- **有文件但用户把 persistence 设为 `paste`** → 遵循 `paste`，不自动写文件。
- **关闭某模块** → 不删除已有数据，只停止更新。

---

## 八、归档（仅 `persistence: file`）

- 归档写在当前项目目录 `projects/<id>/` 下：`sessions/YYYY-MM-DD/session.md` 每次追加：本次主题、证据、缺口、下一步。
- `history/index.md` 只追加，**恢复时不读**。
- `state.md` 始终只保留当前状态 + 最近一次会话摘要，防止无限膨胀。
- `assessment.history` 超过 20 条时，先把更早记录追加到 `history/assessment.md`，再从 `state.md` 截断；`interview.last` 只留最近一次，被替换的旧报告追加到 `history/interview.md`。
- `paste` / `off` 下不自动创建或追加归档；`off` 下用户显式保存也只写所请求的状态，不附带归档。`paste` 淘汰 history 或旧面试报告前先说明，需要时展示供用户自行复制。

---

## 九、状态迁移（`schema_version`）

系统版本（技能目录 `VERSION`）与状态版本（`schema_version`）是两件事：升级系统不必然改状态格式。

- `schema_version` 缺失按 `1` 处理。同一主版本内新增字段一律可选，读取时按第二节默认值补齐，**不回写、不迁移**。
- 需要跨主版本迁移时（如 `1` → `2`）：先备份原文件为 `state.schema<旧版本>.md`，列出将改动的字段与不可逆项，用户确认后才写回；**不自动迁移、不静默丢弃旧数据**。
- 没有明确迁移规则或迁移失败：保留原文件不动，请用户继续用旧版或在新项目中重新生成状态；不猜测旧字段含义，不把旧数据硬套进新格式。
- 迁移只由 persistence 执行；`persistence:off` 时只说明差异，不写文件或块。
- 迁移完成后更新 `schema_version`，并在会话摘要里写明「已从 X 迁移到 Y」。主版本不兼容且无法迁移时，按第四节要求用户重新生成。
