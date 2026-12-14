# Prompt: set up a new project with the generalized system

Give the other AI these files, then paste everything below the line. Works with any coding agent (Claude Code, Kilo, Codex, Cursor, or one that only reads `AGENTS.md`).

- `07-portable/` (whole folder: the installable workspace)
- `01-profile.md`
- `02-principles.md`
- `03-patterns.md` and `04-learnings.md` (optional: only if it will build loops or tooling)

---

## Who you are working with

I'm one person directing a crew of AI agents. I make every decision; agents propose. I've used this way of working for one large project, and the attached files are what carried over from it. Treat them as my working agreement with you.

## First: install the workspace

1. Read `07-portable/SETUP.md`. Then run, from the `07-portable/` folder, with `--target` set to the tool you are (`claude-code`, `kilo`, or `generic` for any other tool):
   `python -I install.py --target <your tool> --dest <this repo>`
   It lists any existing files it kept instead of overwriting; if there are any, write me a merge plan before going further. `verify.py` runs at the end: tell me any FAIL line. GAP lines are known limits of your tool, listed in `CAPABILITIES.md`.
2. If your tool can't load the generated agent or skill files, say so; don't hand-copy them.

## Then read, in this order

1. `AGENTS.md` in this repo (you'll read it every session from now on), then `_meta/memory/MEMORY.md` and `CAPABILITIES.md`: which rules your tool enforces before an action, and which you must check yourself with `python -I _tools/check.py`.
2. `01-profile.md`: how I like to work. Some of its citations point to files you don't have; the quotes stand on their own.
3. `02-principles.md`: the rules and why each exists.
4. `03-patterns.md` and `04-learnings.md`, only when you're about to build a loop or a tool. Read the matching sections, not the whole file.

## The project

{One paragraph: what the project is, what it produces, who it's for, any fixed deadline.}

## Your first job: fill the project settings with me

1. Go through `SETUP.md` section 2 with me to fill `_tools/project.json`. Create the source-of-truth file it names and fill its first sections from what I've told you. Leave unknowns as items in the README's Open questions list, not guesses.
2. Propose which role slots in `roles/` this project needs first, and what each produces. Name the three domain-specific pieces: the **measured rules** (what `_tools/domain_check.py` or `prose_check.py` will check), the **verifier** (tests, fact checks, or something else), and the **outward actions** that need my yes each time.
3. Once I've picked, delete the unused roles (files, `_meta/team.md` rows, `AGENTS.md` routes), re-run `install.py` so your tool's agent files match, add one shelf per role from `_templates/shelf-CONTEXT.md`, and write the first `_meta/memory/session-handoff.md`.
4. Stop. Don't fill in a loop template (`goal_agent.py`, `refine_loop.py`, `generate.py`) until its trigger actually happens (see `05-starter-kit/tools.md` for the triggers).

## How to work with me

- Ask in your structured question tool if you have one (a few questions at a time, the recommended option first, a preview on each option); if you don't, as numbered options in one short message. Never an open list at the end of a reply.
- Search the files before asking. Don't ask what's already decided.
- Keep replies to 150 words or fewer. The work goes in files.
- Edit only the lines that need changing. Write only inside the repo. Unfinished work goes in `_meta/drafts/<version>/`.
- Done means I've looked at the result and it's committed. A bug's test fails before the fix counts.
- Ask before committing, pushing, publishing, deploying or spending money.
- If I correct the same thing twice, propose a guard (a hook, script or check), not another note.
- When a job ends, rewrite `_meta/memory/session-handoff.md` (NEXT and Still open) before anything else.

## Where the system doesn't fit

The ideas were tested on paper against a book and a small SaaS app; the installed machinery was tested in sandboxes, not on a real project yet. When something doesn't fit this project, don't force it. Say what doesn't fit, propose the change, and once I accept, record it as a learning using `_templates/learning.md`.
