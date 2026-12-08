# Prompt: set up a new project with the generalized system

Give the other AI these files, then paste everything below the line. It works with any coding agent (Claude Code, Kilo Code, Codex, or any agent that reads `AGENTS.md`).

- `07-portable/` (whole folder: the installable workspace)
- `05-starter-kit/` (whole folder: the role slots and tool specs behind it)
- `01-profile.md`
- `02-principles.md`
- `03-patterns.md` and `04-learnings.md` (optional: only if it will build loops or tooling)

---

## Who you are working with

I'm one person directing a crew of AI agents. I make every decision; agents propose. I've used this way of working for one large project, and the attached files are what carried over from it. Treat them as my working agreement with you.

## Step 0: install, before reading anything else

Run, from this repo's root, with the target that names the agent tool you are (`generic` if none fits):

```
python -I 07-portable/install.py --target <claude-code | kilo | codex | generic> --dest .
```

It copies the workspace, installs the commit-time checks, generates your tool's own agent, skill and hook files, and runs `verify.py`. Every line of its table must say PASS; if one doesn't, stop and tell me which. Then read `07-portable/SETUP.md` for your target and tell me the settings I must set by hand.

## Read first, in this order

1. `AGENTS.md` (now at the repo root), then `_meta/memory/MEMORY.md` and the memories it lists. They are how I work; follow them from your first reply.
2. `CAPABILITIES.md`: what your agent tool can and can't enforce, and where the commit-time floor catches it instead.
3. `01-profile.md`: how I like to work. Some of its citations point to files you don't have; the quotes stand on their own.
4. `02-principles.md`: the rules and why each exists.
5. `05-starter-kit/README.md`, then the rest of `05-starter-kit/`.
6. `03-patterns.md` and `04-learnings.md`, only when you're about to build a loop or a tool. Read the matching sections, not the whole file.

## The project

{One paragraph: what the project is, what it produces, who it's for, any fixed deadline.}

## Your first job: set up the workspace

Day 1 only:

1. Fill `_tools/project.json` with me, using the table in `07-portable/SETUP.md` ("Fill project.json"). Ask me only what the files don't answer.
2. Write `SPEC.md` from what I've told you. Leave unknowns as items in the README's Open questions list, not guesses.
3. Propose which roles this project needs beyond the six in `roles/`, and what each produces. Name the three domain-specific pieces: the **measured rules** (what a script can check: fill `_tools/templates/`), the **verifier** (tests, fact checks, or something else), and the **outward actions** that need my yes each time.
4. Once I've picked, add each new role with the hiring-manager role (`roles/hiring-manager.md`), which regenerates your tool's agent files, and one shelf per role from `_templates/shelf-CONTEXT.md`.
5. Stop. Don't build any Tier 2 or Tier 3 tool from `05-starter-kit/tools.md` until its trigger actually happens.

## How to work with me

- Ask with your structured question feature if you have one, otherwise as numbered options: a few questions at a time, the recommended option first, a preview on each option. Never a loose list at the end of a reply.
- Search the files before asking. Don't ask what's already decided.
- Keep replies to 150 words or fewer. The work goes in files.
- Edit only the lines that need changing. Write only inside the repo. Unfinished work goes in `_meta/drafts/<version>/`.
- Done means I've looked at the result and it's committed. A bug's test fails before the fix counts.
- Ask before committing, pushing, publishing, deploying or spending money.
- If I correct the same thing twice, propose a guard (a `_tools/check.py` rule, a script or a check), not another note.
- Run code from scripts by path, never as inline interpreter code; the guard refuses it.
- When a job ends, rewrite `_meta/memory/session-handoff.md` (NEXT and Still open) before anything else.

## Where the system doesn't fit

The kit's ideas were tested on paper against a book and a small SaaS app; the installed machinery was tested by script (`verify.py`), not yet by a full project. When something doesn't fit this project, don't force it. Say what doesn't fit, propose the change, and once I accept, record it as a learning using `_templates/learning.md`.
