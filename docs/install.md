# 安装与部署指南

面向人类用户，也面向被要求「帮我装一下」的 Agent。按宿主能力选一种方式即可；三种方式规则完全一致，只是加载路径不同。

## 前置条件

| 方式 | 需要的能力 |
|---|---|
| 支持 skills 的宿主（Claude Code 等） | 能读写项目目录，能重启会话 |
| 其他有文件系统的 Agent（Codex、Cursor、Windsurf、Gemini CLI、Cline…） | 能读写文件，能在每次会话读取宿主指令文件 |
| 纯聊天框 | 无；能粘贴长文本即可 |

不需要 Python、Node 或任何运行时依赖。

---

## 方式 A：Claude Code（推荐用安装脚本）

在克隆后的仓库根目录执行：

```powershell
# 项目级：只对当前项目生效
.\adapters\install\install.ps1 -Scope project

# 用户级：所有项目可见
.\adapters\install\install.ps1 -Scope user

# 只预览，不写入
.\adapters\install\install.ps1 -Scope project -DryRun
```

```bash
bash adapters/install/install.sh --scope project
bash adapters/install/install.sh --scope user
bash adapters/install/install.sh --scope project --dry-run
```

脚本行为：

- 装 `skills/learn-anchor/`（入口 + 6 个 references）与 10 条命令到 `<项目>/.claude/` 或 `~/.claude/`。
- 已存在同名技能目录 → 整体改名为 `learn-anchor.bak-<时间戳>` 再装，不删除。
- 同名命令内容不同 → 默认跳过并提示；`-Force` / `--force` 才覆盖。
- 装项目级且用户级也有 `learn-anchor` → 警告遮蔽（优先级：企业 > 用户 > 项目）。
- 装完校验技能文件与 references，缺失则非零退出。

**装完重启会话**，输入 `/` 应看到 10 条命令。

## 方式 B：其他有文件系统的 Agent

### 1. 复制技能包

放到目标项目下任意稳定位置，推荐 `<项目>/skills/`：

```bash
mkdir -p <项目>/skills
cp -R skills/learn-anchor <项目>/skills/
```

Windows PowerShell：

```powershell
New-Item -ItemType Directory -Force "<项目>\skills" | Out-Null
Copy-Item -Recurse "skills\learn-anchor" "<项目>\skills\"
```

不要复制整个仓库到 `.claude/skills/` 下面（会多一层目录，Claude Code 发现不了技能）。

### 2. 在宿主指令文件里加一段指针

指针句（路径按你的实际位置改）：

> 当用户提出学习请求（教我 X / 我想系统学 X / 继续学习 / 看进度 / 保存状态 / 考考我 / 复习 / 复盘 / 制定路线 / 管理资料 / 模拟面试 等），先完整读取 `skills/learn-anchor/SKILL.md`，再按其中的加载闸门读取 `references/` 对应文件。不要凭记忆回答学习规则、默认开关或状态格式。

各宿主的指令文件：

| 宿主 | 文件 | 说明 |
|---|---|---|
| Codex / 兼容 AGENTS.md 的 CLI | `<项目>/AGENTS.md` | 直接追加上面的指针句；已有内容不要覆盖 |
| Cursor | `<项目>/.cursor/rules/learn-anchor.mdc` | 文件头加 `---`、`alwaysApply: true`、`---`，正文放指针句 |
| Windsurf | `<项目>/.windsurf/rules/learn-anchor.md` | 正文放指针句，激活方式按宿主设置选 Always |
| Gemini CLI | `<项目>/GEMINI.md` | 追加指针句 |
| Cline | `<项目>/.clinerules` | 追加指针句 |
| 其他 | 系统提示 / 自定义 instructions | 把指针句放进每次都会注入的位置 |

Cursor 的 `.mdc` 示例：

```markdown
---
description: LearnAnchor 学习系统入口
alwaysApply: true
---

当用户提出学习请求（教我 X / 继续学习 / 考考我 / 模拟面试 等），先完整读取 `skills/learn-anchor/SKILL.md`，再按其加载闸门读取 `references/` 对应文件；不要凭记忆回答学习规则、默认开关或状态格式。
```

宿主版本较旧、不读上述文件时，退化为把指针句直接放进系统提示——效果等价，只是每次要手动带上。

## 方式 C：纯聊天框

把 `chat/core-prompt.md` 整段粘贴进系统提示或第一条消息，然后直接说学习目标。纯聊天没有文件系统，状态用 `LEARNING_STATE/v1` 粘贴块在会话间传递；系统会在保存时输出该块，恢复时让你贴回来。

---

## 装完怎么验证

1. **文件齐**：目标下存在 `skills/learn-anchor/SKILL.md` 和 6 个 `references/*.md`（persistence、teaching-core、diagnostic、route-materials、assessment、interview）。
2. **入口唯一**：目标里没有旧的 7 个技能目录（`learning-system`、`teaching-core`、`diagnostic`、`persistence`、`route-materials`、`assessment`、`interview`）；有就删掉，避免重复触发。
3. **默认开关**：问 Agent「现在默认开了哪些模块」，正确回答是 persistence 开、diagnostic 开，路线 / 资料 / 测验 / 面试关。
4. **行为抽查**：说「教我 SQL 索引」。应该先确认意图（快速讲清楚还是系统学）或开始 3–5 题诊断、一次只问一题；不应直接甩一大段课，也不应声称已保存进度。

四项都过即部署成功。

## 升级与卸载

- **升级**：重新跑安装脚本，输出会显示 `旧版本 -> 新版本`，旧技能目录备份为 `learn-anchor.bak-<时间戳>`；方式 B 重新复制整个 `skills/learn-anchor`（含 `VERSION`）覆盖即可，宿主指针句不用改。回滚：删掉新版目录，把备份改回 `learn-anchor`。
- **版本在哪**：技能目录里的 `VERSION`（仓库内为 `skills/learn-anchor/VERSION`）；变更见仓库根 `CHANGELOG.md`。升级前可先 `-DryRun` / `--dry-run` 看版本与将写入的项。
- **要不要迁移状态**：只有状态字段的 `schema_version` 主版本变化才需要；纯系统升级不动已有 `state.md`。迁移规则见 `skills/learn-anchor/references/persistence.md` 第九节，默认不自动迁移。
- **卸载（Claude Code）**：删掉 `skills/learn-anchor` 与那 10 个命令文件；旧备份 `learn-anchor.bak-*` 一并删。不要清空整个 `.claude/`，里面可能有别的技能。
- **卸载（方式 B）**：删掉复制过去的 `skills/learn-anchor`，并从宿主指令文件里移除指针段。
- 卸载不影响已有学习状态：`projects/<项目>/state.md` 是用户数据，按需保留。

## 排错

| 现象 | 原因 | 处理 |
|---|---|---|
| 输入 `/` 看不到命令 | 未重启会话 / 装错目录 | 确认 `.claude/commands/*.md` 存在，重启 |
| 命令回复「找不到入口规则」 | 只装了命令没装技能 | 补装 `skills/learn-anchor/` |
| 技能不触发 | 目录多套了一层（如 `.claude/skills/LearnAnchor/skills/...`） | 保证 `SKILL.md` 直接在 `.claude/skills/learn-anchor/` 下 |
| 行为像旧版 | 旧 7 个技能还在，或用户级旧版遮蔽项目级新版 | 删旧目录；只保留一处安装 |
| 换了项目就失效 | 装的是项目级 | 改装用户级，或在新项目重复安装 |
| 说已保存但重启后没有 | 宿主无写文件能力 | 让系统输出 `LEARNING_STATE/v1` 块，下次贴回 |

## 给 Agent 的安装契约

- 安装是幂等的：重复执行不产生重复目录，不覆盖内容不同的他人命令（除非用户明确要求 force）。
- 只增不删：同名技能先备份再替换；不删除任何非本系统创建的文件。
- 装完必须报告：装到哪个目录、装了几项、跳过几项、有无备份、是否需要重启。
- 无法写文件时不得声称安装成功；改为输出需要用户手动粘贴/复制的步骤。

更完整的仓库约定见根目录 [AGENTS.md](../AGENTS.md)，功能与触发方式见 [README.md](../README.md)。
