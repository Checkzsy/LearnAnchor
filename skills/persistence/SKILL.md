---
name: persistence
description: 学习状态协议。当需要保存学习进度（save state）、恢复学习（resume from）、跨会话继续、或修改系统开关时使用。定义 state.md 的唯一 schema、纯聊天状态块的有损投影规则、缺失字段的默认值，以及能力不足时的降级与诚实规则。
---

# 状态协议 v1

## 一、唯一状态源

| 环境 | 状态载体 | 地位 |
|---|---|---|
| `persistence: file` | `projects/<id>/state.md` | 权威源 |
| `persistence: paste`（纯聊天默认） | `LEARNING_STATE/v1` 可粘贴块 | 同一协议的**有损投影** |

对话历史不是跨会话状态源——不能依赖「模型记得上次说过什么」。同一会话**只用一份当前状态**，不把文件和块各自推进。`persistence: off` 时只在本会话内更新，不自动写文件或输出块。

**同时出现时**（已有 state.md，用户又粘贴了块）：本次恢复以**粘贴块为准**，先比较两边 `position.updated`；文件更新则提醒「文件里的进度更晚，用哪个？」并等用户选择。不做自动合并（互转属于 P2）。

---

## 二、state.md 结构

三个 marker 区块。恢复时只读 `CORE` + `OPTIONAL` + 最近一条 `SESSION`：

```markdown
<!-- STATE:CORE_START -->
schema_version / project / config / capabilities / position / skills
<!-- STATE:CORE_END -->

<!-- STATE:OPTIONAL_START -->
route / materials / diagnostic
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
config:
  persistence: file | paste | off
  diagnostic: on | off
  route: on | off          # P1 固定 off；P2 才可 on
  materials: on | off      # P1 固定 off；P2 才可 on
  assessment: off
  interview: off
capabilities:
  filesystem: yes | no
  code_execution: yes | no
  web_access: yes | no
position:
  current_skill: <技能 id>
  current_step: <当前在做什么>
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
    evidence: [{ type: <证据类型>, note: <任务、作答及有无提示的简短摘要>, date: <YYYY-MM-DD 或 null> }]
    gaps: [<未掌握点>]
route:
  source: provided | generated | mixed
  confirmed: true | false   # 未确认为 true 前，一律当草案
  current_stage: <阶段 id>
  stages: [{ id, name, status: pending|active|passed|skipped, acceptance: <验收标准> }]
materials:
  - { id, name, location, role: primary|supplementary|practice,
      origin: user-provided|agent-generated|externally-verified|student-confirmed,
      verified: true|false }
diagnostic:
  completed: true | false
  skipped: true | false      # 尚未完成诊断的项目被主动跳过；completed=true 时保持 false
  baseline: <一句话基线>
  unresolved: [<未探明项>]
session:
  last_summary: <上次学完到哪>
  misconceptions: [<误区>]
  next_review: <YYYY-MM-DD>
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
| `skills[].target` | 继承 `project.target_level` |
| `skills[].level` | 0 |
| `skills[].type` | concept；块中只用上表的英文规范值 |
| `skills[].parent` | null；不按 id 前缀猜父子关系 |
| `skills[].acceptance` | 按 `type` 的标准验收 |
| `skills[].evidence / gaps` | 空列表 |
| `position.status` | learning |
| `position.updated` | 当天；初始化或恢复缺失时置为当天，不声称是原日期 |
| `config.persistence` | 有文件系统 → file；否则 paste；新项目先沿用本会话已明确的开关 |
| `config.diagnostic` | on |
| 其余模块开关 | off |
| `route.source` | generated |
| `route.confirmed` | **false**（有资料也不自动确认） |
| `route.current_stage` | 空；P1 不创建阶段表 |
| `materials[].role / origin / verified` | primary / user-provided / false |
| `diagnostic.completed / skipped` | false / false |
| `diagnostic.baseline / session.last_summary` | 空文本 |
| `diagnostic.unresolved / session.misconceptions` | 空列表 |
| `session.next_review` | 未安排；不按证据日期猜测 |

缺少 `project.id/goal` 或技能 `id/name` 等定位信息时，先请用户补充，不虚构。`position` 的缺失锚点同样不猜。证据类型只用 `recall / explain / apply / build / debug / transfer / teach_back`；缺少任务摘要或日期的旧证据可以保留，但不作为新升级的依据，也不因此降低已存等级。

### 省略规则

- **从未启用且没有数据**的模块：整块省略，不写空结构。
- **用过之后被关闭**的模块：**保留已有数据，只停止该模块的主动更新**；重开不重新初始化。
- **P1 初始化元数据例外**：`route.source/confirmed` 和用户提供资料的最小条目即使对应模块从未开启也要保留。它们用于标记技能树草案与资料来源，不代表启用了 P2 路线或资料管理；确认技能树时由 diagnostic 写 `route.confirmed=true`。

---

## 三、save state 块（可粘贴投影）

块是 state.md 的有损投影，以一页为目标，**不为压缩而截断必要状态**。模板中的占位符要替换成真实值，`config` 必须写当前完整开关，不能固定重置诊断：

```text
LEARNING_STATE/v1
project=<id> goal=<目标> target=<级>
config=persistence:<file|paste|off>,diagnostic:<on|off>,route:off,materials:off,assessment:off,interview:off
position=<技能id>|<步骤>|status=<learning|paused|completed>|next=<下一步>|updated=<YYYY-MM-DD>
skill=<id>|<name>|<type>|<级>/<目标>|parent=<父id或null>|ev=<证据type>~<note>~<date>;<证据type>~<note>~<date>|gap=<缺口>;<缺口>|accept=<非标准验收>
route=<当前阶段，可空>|source=<provided|generated|mixed>|confirmed=<yes|no>
material=<id>|<name>|<role>|<origin>|<yes|no>|location=<路径、URL或贴入位置>
diag=<yes|no|skipped>|baseline=<一句话>|unresolved=<未探明项>;<未探明项>
mis=<误区>;<误区>
last=<上次摘要>
next_review=<YYYY-MM-DD>
END_LEARNING_STATE
```

映射与损失（恢复时按此还原，不臆造）：

| state.md 字段 | 块中位置 | 说明 |
|---|---|---|
| `project.id/goal/target_level` | `project=` | 保留；`created/updated` 不写，恢复时沿用现有文件或置为当天，不声称是原日期 |
| `config.*` | `config=` | 完整保留实际值；P1 未安装模块始终 off；file 在无文件能力的宿主降为 paste 并说明，off 不自动开启 |
| `capabilities` | 不写 | 恢复时重新探测 |
| `position.*` | `position=` | 完整保留 |
| `skills[].id/name/type/level/target/parent` | `skill=` / `parent=` | 完整保留；父 id 显式记录，不按前缀推断 |
| `skills[].evidence` | `ev=` | 每条保留 type、简短 note、date；note 要区分任务、作答和有无提示，以判断独立性 |
| `skills[].gaps` | `gap=` | 保留列表 |
| `skills[].acceptance` | `accept=` | 仅非标准验收必写；标准验收按 `type` 推导 |
| `route.current_stage/source/confirmed` | `route=` | 保留；`route.stages` 阶段表不写，恢复后未知，不臆造；P1 不创建或推进阶段 |
| `materials` | `material=` | 保留 id/name/role/origin/verified/location；最小资料引用不是 P2 管理 |
| `diagnostic.completed/skipped/baseline/unresolved` | `diag=` | yes → true/false；no → false/false；skipped → false/true；后两项保留 |
| `session.*` | `mis=` / `last=` / `next_review=` | 保留 |

规则（纯聊天合并版使用同一规则）：
- 每个技能、每条资料各一行；`|` 分字段，`;` 分列表，证据条目内用 `~` 分 type/note/date；`config` 用 `,` 分开关、`:` 分键值，项目行用空格分键值。
- **只编码叶子值，不编码结构分隔符**：值中的 `%` `|` `;` `=` `,` `~` 空格、换行、回车、制表符依次用 `%25` `%7C` `%3B` `%3D` `%2C` `%7E` `%20` `%0A` `%0D` `%09`。先处理 `%`，恢复时先分结构，再对值解码一次，不能二次解码。
- `type` 使用第二节英文规范值；`parent=null` 表示顶层，缺失也默认 null。`verified` / `confirmed` 的 yes/no 映射 true/false，缺失为 false；有资料不代表已确认技能树。
- `ev` 中同一问题的重复作答不算两份独立证据，即使日期不同。只有 type 的旧条目、或缺 note/date 的条目保留为未知详情，**不计入新升级**；不降低已存等级，也不从类型猜作答内容。日期未知用 null。
- 缺失字段使用第二节默认值；无数据的可选字段可省略。已使用后关闭的模块仍保留数据；P1 的 `route.source/confirmed`、资料引用即使从未开启对应模块也不得省掉。

---

## 四、恢复（resume from:）

- `resume from: <块>` 是**解析并恢复**的入口，不是生成状态块的命令；用户说「保存状态」时才生成块。
- 宽松解析：未知字段忽略；缺失字段按第二节默认值补齐，**不推断**。
- 恢复出的 `config` 按实际值使用：`persistence:off` 保持关闭，`diagnostic:off` 保持关闭，不重置成 on。`persistence:off` 下恢复只在本会话生效，不自动写回文件。
- 恢复 `diagnostic.completed=false, skipped=true`：沿用未诊断路径，不重跑诊断。恢复 `completed=false, skipped=false` 且 `diagnostic:off`：不补做诊断，按 diagnostic 1.5 做最小拆分并标 `skipped=true`，不因「无基线」拒绝路由。`completed=true` 的项目不再进入诊断；用户说「重新摸底」或「补诊断」（同义）时，先确认是否忽略旧基线，再明确开始一次新诊断，不因重开开关而自动重测。
- 恢复后 `route.confirmed=false`（含 `skipped=true` 的最小拆分草案）：先展示技能树草案与建议起点并请求确认，**确认前不进入教学**；用户确认后写 `route.confirmed=true` 再续学。
- 「继续学习」但既无状态文件也无粘贴块：请用户粘贴 `LEARNING_STATE/v1` 块或给出学习目标；**不凭对话历史推断进度，不自动进入诊断**。
- `capabilities` 恢复后重新探测；文件能力缺失时把 `persistence:file` 降为 `paste` 并说明，不空称已持久化。
- `schema_version` 主版本不兼容 → 要求用户重新生成。
- 恢复后先复述一句：「上次在 X，下一步 Y，继续？」此条只做陈述；教学问题放在用户确认后的下一条消息，**不在同一消息里再追问一个问题**。
- **不重跑诊断**，除非用户明确要求，或学习目标已改变且诊断开启；诊断关闭时目标改变只重做最小拆分。

---

## 五、读写边界

| 模块 | 读取 | 只允许写入 |
|---|---|---|
| persistence | 全部 | `project` / `config` / `capabilities` 初始化、全部字段的落盘与格式转换 |
| diagnostic | goal、materials、skills、project.target_level | `diagnostic`、初始 `skills`（含 `target` / `acceptance` / `parent`）、`route.source/confirmed`（草案标记）、`position.current_skill/current_step/next_action/status/updated`、`materials` 条目 |
| teaching-core | position、skills、route、session、project | `skills` 的 level/target/evidence/gaps、`project.target_level`、`position.current_skill/current_step/status/next_action/updated`、`session.next_review`、`session.last_summary` |
| route-materials（P2） | goal、skills、materials | `route` 全字段、`materials` |
| assessment（P3） | skills、gaps、session | `session`（含覆盖 `next_review`）、归档（仅 `file` 模式） |
| interview（P3） | skills、gaps、session | interview 摘要（记作 evidence） |

**新建项目**：`persistence: file` 时由 persistence 初始化 `projects/<id>/state.md` 骨架（`project` / `config` / `capabilities` 空位），diagnostic 再补 `diagnostic` / `skills` / 锚点；`paste` / `off` 时只在会话内建立同样的骨架，不创建文件、不写归档。

**目标变化重置**：用户的新目标与 `project.goal` 不同时，默认**新建项目**（新 `project.id`），旧项目原样保留。用户坚持在原项目重置时：

1. `diagnostic:on` 先确认旧基线作废；`off` 直接重做最小拆分。
2. **替换** `skills`（不与旧树合并）、`diagnostic`（`completed` / `skipped` / `baseline` / `unresolved` 全部重写）、`position` 锚点；`route.source` 按新目标来源重写、`route.confirmed=false`；清空 `session.next_review`；更新 `project.goal` 与 `project.target_level`。
3. 保留 `materials` 中仍适用的条目，不适用的移除。
4. 旧数据在 `file` 模式下先归档到 `projects/<id>/archive/<旧 updated>/`，`paste` / `off` 在重置前提示用户自行保存旧块。
5. 「重新摸底」不换目标时：同样重新拆分并**替换** `skills` 整树与 `diagnostic`（不保留旧树条目、不与旧树合并），`project.goal` 不变；重置前先请用户确认丢弃旧 `skills` 与基线。

---

## 六、开关语义

| 开关 | 正式取值 | 默认 | 说明 |
|---|---|---|---|
| persistence | `file` / `paste` / `off` | 有文件系统 → `file`，否则 `paste` | 用户说「开持久化」时按宿主能力选 `file` 或 `paste`，不把 `on` 当字面值。`file` 每轮结束增量更新 state.md；`paste` 每轮结束更新会话内状态并可用「保存状态」导出块；`off` 不自动写文件、不自动生成或归档状态块，但用户显式说「保存状态」时可保存一次，保存不自动改回开启 |
| diagnostic | `on` / `off` | `on` | off 但未诊断的项目：跳过 3–5 题摸底，仍做最小目标拆分、按技能 `type` 的标准验收写入、标注「未诊断」并请用户确认起点。自报等级不作为掌握证据，初始等级**只写 0 或 1**，2 级及以上必须由后续教学证据产生。写 `diagnostic.skipped=true`、`completed=false`。已完成的诊断关闭后保留 `completed=true` 与基线，数据不删 |
| route | `off`（P1 不可开启） | `off`（P2） | P1 未安装；off 不启用路线管理，P2 才可开启 |
| materials | `off`（P1 不可开启） | `off`（P2） | P1 未安装；off 不启用资料管理，P2 才可开启 |
| assessment | `off` | `off`（P3） | 测验、复盘、进阶复习 |
| interview | `off` | `off`（P3） | 结构化问答评估 |

**只能开启已安装的模块。** P1 只有 persistence / diagnostic 可切换；默认关闭的 route / materials / assessment / interview 即使说「开启」也如实回答「尚未安装（P2/P3）」，不模拟、不写 on。`config` 导出的是真实取值，不固定重置 diagnostic。

关闭模块时保留数据，只停止该模块的主动更新；从未启用且没有数据的模块整块省略。P1 起始的 `route.source/confirmed` 草案标记与用户提供资料的最小引用不属于 P2 管理，仍按第二节保留。

**关闭当下的开关**可在本轮收尾按新开关写一次，否则下次恢复会读回旧值；此后再无自动写入。若宿主没有文件能力，`persistence` 只能为 `paste` 或 `off`，恢复从粘贴块进行。

---

## 七、降级与诚实

- **无文件系统且 `persistence: paste`** → 用户说「保存状态」时输出块，并说「**状态块已生成，请自行保存**」；**不得声称已持久化**。只有在实际输出块后才能这么说，未输出时不得空称已生成。`off` 时不自动出块。
- **`persistence: file`** → 每轮结束更新 `state.md`，**只写增量，不重写整份**；`save state` 时更新文件，可选附打印块。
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
- `paste` / `off` 下不自动创建或追加归档；`off` 下用户显式保存也只写所请求的状态，不附带归档。
