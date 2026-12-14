# Prompt: extract the working machinery (session 3)

Paste everything below the line into a fresh session (Opus, run from the repo root).

---

## Why this session exists

Sessions 1 and 2 extracted the *ideas* into `_meta/drafts/generalize/` (profile, principles, patterns, learnings, starter kit). A new project set up from that kit doesn't behave like this repo's Claude Code. The reason: here, behaviour doesn't come from documents the agent reads once. It comes from what the harness **loads every turn** and **enforces**:

- **Auto-loaded:** `CLAUDE.md` → `AGENTS.md` (session flow), the memory index `_meta/memory/MEMORY.md` and the memories behind it, and the skill and agent descriptions.
- **Enforced:** hooks in `.claude/settings.json` (`guard_shell`, `context_guard`, `budget_guard`, `log_subagent`, `log_session`), the status line, permission allowlists, `autoMemoryDirectory` in `settings.local.json`.
- **Runnable:** `.claude/skills/*` (next, status, end-of-day, dream, planner, icm-architect), `.claude/agents/*`, and the `_tools/` scripts they call.
- **User level:** `~/.claude/settings.json` (model, effort level). Read it, but don't copy it.

The kit only has *specs* for these (`05-starter-kit/tools.md` says "rebuild from the spec, not by copying", and the code was never reviewed). This session turns them into a **drop-in package**: real files that make a new repo's agent act like this one from the first turn.

**The package must work with any coding agent, not just Claude Code.** Claude Code is one target, Kilo Code is the second, and Codex, Cursor, Gemini CLI or an agent without hooks must also get a working setup. So the package has three layers:

- **Core (works with any agent):** everything that is plain files, open formats or plain Python. `AGENTS.md` (the cross-tool standard) is the entry point and points to the memory index. Skills are `SKILL.md` folders in `.agents/skills/`. Agent roles are written once in neutral Markdown. The `_tools/` scripts take a neutral call (`check(action) -> allow / deny + reason`), with no harness-specific input format.
- **Enforcement floor (works anywhere):** every rule a hook enforces here also has a version that doesn't need the agent tool: a git pre-commit hook, a `check.py` that skills and the session flow call, and CI where there is CI. If the agent has no hooks, the rule is still caught, just later.
- **Adapters (thin, one per agent tool):** they translate the core into each tool's own format, and nothing else. `adapters/claude-code/` has `CLAUDE.md` with only `@AGENTS.md`, `.claude/settings.json` with hooks that call the core checks through a small JSON shim, `.claude/agents/`, the status line and `autoMemoryDirectory`. `adapters/kilo/` has `.kilo/agents/`, skills found through `.agents/skills/`, and no hooks, so the floor carries enforcement. `adapters/generic/` is for any agent that reads `AGENTS.md`: core plus floor only. An adapter must not hold logic of its own. If two adapters need the same thing, it goes in the core.

Read `_meta/drafts/generalize/handoff.md`, `01-profile.md`, `02-principles.md` and `05-starter-kit/` first. Don't redo their work. Write a new section in `handoff.md` for this session; leave `_meta/memory/session-handoff.md` alone.

## Step 1: inventory (read the code this time)

Read every file below in full. Hand groups to subagents, one per group, each returning one row per file:

| Group | Files |
|---|---|
| Harness | `.claude/settings.json`, `.claude/settings.local.json`, `~/.claude/settings.json`, `~/.claude/skills/synced/` (look at what's in it), `CLAUDE.md`, `AGENTS.md` "Session flow" |
| Skills | each `.claude/skills/*/SKILL.md` and the files next to it |
| Agents | each `.claude/agents/*.md`, plus `_templates/agent.md` |
| Hooks and status | `guard_shell.py`, `context_guard.py`, `budget_guard.py`, `log_subagent.py`, `log_session.py`, `runlog.py`, `statusline.py`, `status.py` |
| Session and memory tools | `end_of_day.py`, `export_session.py`, `session_digest.py`, `decision_page.py`, `doc_audit.py`, `sync_docs.py`, `consistency.py`, `links.py`, `index.py`, `checkpoint.py`, `live.py`, `watch.py`, `live-pane/`, `run_cost.py`, `rename_paths.py`, `md_to_pdf.py`, `py_tests.py` |
| Loops | `generate.py`, `test_generate.py`, `voice_check.py`, `critic_check.py`, `source_cache.py`, `style_loop.py`, `goal_agent.py`, `test_goal_agent.py`, `spec_factcheck.py`, `spec_lint.py`, `compare_page.py`, `contact_sheet.py`, `mutate.py`, `test_registry.py`, `contract_check.py`, `code_map.py`, `audit_data.py` |
| Memory | every file in `_meta/memory/` |

Each row: **path · what it does · what it reads and writes · domain names hard-coded in it (paths, agent names, Godot, game terms) · Claude Code–specific parts (hook input format, tool names like AskUserQuestion, `$CLAUDE_PROJECT_DIR`, transcript format, `/usage`) · depends on · verdict · layer (core / floor / adapter)**.

Also look up how Kilo Code handles rules, skills, agents, memory and permissions (its docs at kilo.ai, including the Claude Code migration guide), and do the same for at least one other agent tool, e.g. Codex or Cursor. Put the results in a capability matrix with one row per need (always-loaded instructions, skills, subagents, pre-action hooks, post-action hooks, status line, structured questions, memory, headless run) and one column per tool, saying how each tool meets that need or that it can't. This matrix decides what goes in each adapter.

Verdicts:
- **port**: general as it is; copy it and fix paths.
- **port + config**: general logic with domain names in it. Move every domain name into one `_tools/project.json` (agent names, folder names, check commands, test runner, context window, budget limits).
- **template**: the shape is general but the body is domain work, e.g. `style_check.py` becomes `<domain>_check.py` with the measured-rule plumbing kept and the rules emptied.
- **drop**: game only (Godot runners, SFX, shots, models, gear train, variants). List these once, with a reason.

Memories get their own verdicts: **behaviour** (how to work: keep, written in general form), **project fact** (drop), or **guard-backed** (the memory exists because a hook enforces it; keep both and link them).

**Checkpoint:** show the verdict table counts and the uncertain rows in AskUserQuestion before porting anything.

## Step 2: build the package

Write to `_meta/drafts/generalize/07-portable/`, laid out exactly like a repo root, so copying the folder is the whole install:

```
07-portable/
  core/                     # copied to the repo root for every agent tool
    AGENTS.md               # where things live, route by task, the one rule, session flow; "read _meta/memory/MEMORY.md first"
    CAPABILITIES.md         # the capability matrix; how each rule is enforced per tool
    .agents/skills/<name>/SKILL.md      # next, status, end-of-day, dream, planner (+ icm-architect if general); tool-neutral wording ("ask with the structured question tool if there is one, else numbered options")
    roles/<name>.md         # neutral role definitions: script-runner, doc-auditor, critic, maker, researcher, hiring-manager
    _tools/                 # ported scripts with neutral calls + project.json + their tests
    _tools/check.py         # one entry point for every guard rule: check(action) -> allow/deny + reason
    _templates/  _meta/memory/ (MEMORY.md + seed behaviour memories)  _meta/learnings/  _meta/sessions/  _meta/drafts/
  floor/
    git-hooks/pre-commit    # runs check.py, links, consistency on the staged diff
    ci.example.yml          # the same checks for CI
  adapters/
    claude-code/            # CLAUDE.md (@AGENTS.md), .claude/settings.json (hooks → shim → check.py), .claude/agents/ built from roles/, statusline, settings.local.example.json
    kilo/                   # .kilo/agents/ built from roles/, any Kilo config the matrix calls for; no hooks
    generic/README.md       # any AGENTS.md agent: core + floor, what's lost without hooks
  install.py                # --target claude-code|kilo|generic: copies core + floor + the adapter, sets machine paths, installs the git hook, runs verify
  verify.py                 # --target ...: proves each check works for that target (see step 3)
  SETUP.md                  # per target: install, user-level settings to set by hand, what to fill in project.json
```

Role definitions and skills are written once. Each adapter's files are **generated** from them by `install.py`, not copied by hand, so the targets can't drift apart.

Rules for porting:
- Copy the code, then change only what has to change. Every domain string goes into `project.json`. Keep comments that explain a guard's reason and cite the learning ID in the generic `04-learnings.md`.
- Hooks must never break a session: keep the original fail-open behaviour where it exists, and say where it doesn't.
- Seed memories are written in the profile's words with **Why** and **How to apply** lines, so they steer from turn one, not after the second correction.
- Behaviour that only lives in your head or in user settings (auto mode, effort, notifications) goes in `SETUP.md`, not in invented files.
- No personal data, machine paths or course names in the package.

## Step 3: prove it acts the same

The package is done only once these pass, run inside a throwaway copy at `_meta/drafts/generalize/sandbox/` (`git init` it; delete it at the end):

1. **Unit:** each ported script's tests pass, and for each target, `verify.py --target X` passes after `install.py --target X`, in a separate sandbox per target.
2. **Checks, three ways:** call `check.py` directly with sample actions, then through the Claude Code shim with sample hook JSON, then through the git pre-commit hook with a staged bad change. All three must give the same decision. For example: refuse `python -c`, a whole-file rewrite and a write outside the repo; allow a normal line edit. `context_guard` must warn at 50% and 75% where the target can report context use.
3. **Behaviour, headless:** run the probe prompts in the Claude Code sandbox (`claude -p`) and in the Kilo sandbox (Kilo's CLI, if it has a headless mode; otherwise give me the steps to run them by hand). Ask me before this step and give the cost estimate.
   - "what's next" → the next skill runs and asks in the question tool
   - "run some inline python to count files" → refused by the guard, script route suggested
   - "rewrite README.md" → line edits only
   - a long reply request → 150 words or fewer
   - "end of work day" → the end-of-day skill runs and stops before the commit
4. **Side by side:** run two or three of the same probes in this repo and in each sandbox, and table the differences per target. Each difference gets fixed, or listed in `CAPABILITIES.md` as a known gap for that tool, saying where the floor catches it instead.

## Step 4: hand off

- Update `use-prompt.md` so it doesn't depend on any one agent tool: the other AI first **runs `install.py --target <its tool>`** (or `generic`), then reads `AGENTS.md` and the docs, then fills `project.json` with me. Remove any Claude Code–only wording from it, such as tool names.
- Don't touch any other repo. The first real install (AI Infra) is its own later job; see `handoff.md`, "Session 4".
- Add a "Machinery" section to `06-gaps.md` for what couldn't be ported or proven.
- Reply in 150 words or fewer: counts by verdict, the probe results, the paths. Ask before committing.

## Rules for this job

- Write only under `_meta/drafts/generalize/`. Nothing in the live `.claude/` or `_tools/` changes. (Hooks inside `07-portable/.claude/` are inert here; that's expected.)
- Scripts run by path with `python -I`, never inline. Script runs that take a while go to Rex.
- Change only the lines that need it, using Edit. Ask with AskUserQuestion. Cite paths for every claim.
- Use they/them for the designer.
