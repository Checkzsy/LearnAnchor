# LearnAnchor — agent instructions

Portable, protocol-first learning system. One entry skill plus seven reference modules; no runtime code required. This file is for any AI agent that is asked to use, install, or modify this repository. Read it before acting.

## Layout

```
skills/learn-anchor/SKILL.md          single entry: triggers, routing, switches, gates
skills/learn-anchor/VERSION           system version, also copied into installed bundle
skills/learn-anchor/references/       persistence, teaching-core, diagnostic,
                                      route-materials, assessment, interview,
                                      repo-learning
chat/core-prompt.md                   standalone merged prompt for plain chat
CHANGELOG.md                          current capability overview
adapters/claude-code/commands/        11 optional slash-command wrappers
adapters/install/                     install.ps1 / install.sh
docs/install.md                       per-host install steps and verification
README.md                             user-facing overview (Chinese)
THIRD_PARTY_NOTICES.md                upstream MIT notice
```

## Hard invariants — do not break these

1. **Protocol over code.** The system is Markdown. Do not add runtime dependencies, build steps, or scripts for behavior that the prompts already define.
2. **Single entry.** All learning requests enter through `skills/learn-anchor/SKILL.md`. Never split the seven modules back into independent skills, never rename the skill directory, never add a second entry.
3. **References gate.** Before diagnosis, teaching, route/materials, quiz/review, interview, or state read/write, the entry requires reading the matching `references/*.md`. If a file cannot be read, degrade and say so; never invent its rules from memory.
4. **One state schema.** `LEARNING_STATE/v1` is defined only in `skills/learn-anchor/references/persistence.md`. The copy in `chat/core-prompt.md` must stay byte-identical to it. Do not add a third copy.
5. **No fabricated state or evidence.** If you cannot write files, say "not saved" and emit a paste block instead. Never claim persistence you do not have.
6. **Defaults:** `persistence: on`, `diagnostic: on`, `route/materials/assessment/interview: off`. Turning a module on means "available", not "currently running". An off module may run once after explicit user consent without changing the switch.
7. **Compatibility:** `schema_version` stays `1`; new fields are optional with defaults; old states must still load.
8. **Versioning:** the system version lives only in `skills/learn-anchor/VERSION` (semver). Any behavior change must bump it, add a `CHANGELOG.md` entry, and update the version sentence in `chat/core-prompt.md`. Do not reuse `schema_version` for this; state migration rules live in `references/persistence.md` section 9.

## How to install (when a user asks you to deploy this)

**Claude Code** — use the installer, do not hand-copy:

```powershell
.\adapters\install\install.ps1 -Scope project   # or -Scope user; add -DryRun to preview
```
```bash
bash adapters/install/install.sh --scope project # or --scope user; add --dry-run to preview
```

**Any agent with file access but without skill support** — copy the bundle into the user's project, then add a pointer to the host instruction file:

```bash
mkdir -p <project>/skills
cp -R skills/learn-anchor <project>/skills/
```

Pointer text (adapt the path):

> When the user asks to learn a topic (教我 X / 继续学习 / 考考我 / 复习 / 模拟面试 / 制定路线 …), read `skills/learn-anchor/SKILL.md` in full first, then follow its references gate. Do not answer learning requests from memory.

Host instruction files: `AGENTS.md` (Codex and compatible CLIs), `.cursor/rules/learn-anchor.mdc` (Cursor), `.windsurf/rules/learn-anchor.md` (Windsurf), `GEMINI.md` (Gemini CLI), `.clinerules` (Cline), or the system prompt itself. Full snippets: `docs/install.md`.

**Plain chat box** — paste all of `chat/core-prompt.md` into the system prompt or first message. No install.

## Verify an install

- `skills/learn-anchor/SKILL.md` and all seven `references/*.md` exist at the target.
- Each slash command mentions `learn-anchor` and routes through it.
- Asking the agent "restate the default switches" returns: persistence on, diagnostic on, route/materials/assessment/interview off.
- A first learning request triggers the intent guard or a 3–5 question diagnostic, one question at a time — not a dumped lecture and not a fabricated progress claim.

## Do not

- Copy the repository root into `.claude/skills/` (one extra directory level means the skill is not discovered).
- Overwrite an unrelated same-named skill or command without backing it up; the installer does this, hand copies do not.
- Edit `THIRD_PARTY_NOTICES.md` or relicense upstream material.
- Rewrite user-facing docs in English: `README.md` and `docs/install.md` are Chinese by design; this file stays English for cross-agent portability.

## Read next

`docs/install.md` for per-host details, `README.md` for the user-facing overview, `THIRD_PARTY_NOTICES.md` for licensing.
