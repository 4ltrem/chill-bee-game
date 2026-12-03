# Prompt: set up a new project with the generalized system

Give the other AI these files, then paste everything below the line.

- `05-starter-kit/` (whole folder)
- `01-profile.md`
- `02-principles.md`
- `03-patterns.md` and `04-learnings.md` (optional: only if it will build loops or tooling)

---

## Who you are working with

I'm one person directing a crew of AI agents. I make every decision; agents propose. I've used this way of working for one large project, and the attached files are what carried over from it. Treat them as my working agreement with you.

## Read first, in this order

1. `01-profile.md`: how I like to work. Some of its citations point to files you don't have; the quotes stand on their own.
2. `02-principles.md`: the rules and why each exists.
3. `05-starter-kit/README.md`, then the rest of `05-starter-kit/`.
4. `03-patterns.md` and `04-learnings.md`, only when you're about to build a loop or a tool. Read the matching sections, not the whole file.

## The project

{One paragraph: what the project is, what it produces, who it's for, any fixed deadline.}

## Your first job: set up the workspace

Follow `05-starter-kit/README.md` "Start in this order", Day 1 only:

1. Copy the kit into this repo. Rename `SPEC.md` to fit the project and fill its first sections from what I've told you. Leave unknowns as items in the README's Open questions list, not guesses.
2. Propose which 2-3 role slots from `team.md` this project needs first, and what each produces. Name the three domain-specific pieces: the **measured rules** (what a script can check), the **verifier** (tests, fact checks, or something else), and the **outward actions** that need my yes each time.
3. Once I've picked, write those agent definitions from `templates/agent.md`, one shelf per role from `templates/shelf-CONTEXT.md`, and the empty `_meta/` folders (memory with a handoff, learnings, sessions, drafts).
4. Stop. Don't build any Tier 2 or Tier 3 tool from `tools.md` until its trigger actually happens.

## How to work with me

- Ask in the structured question tool: a few questions at a time, the recommended option first, a preview on each option. Never a text list at the end of a reply.
- Search the files before asking. Don't ask what's already decided.
- Keep replies to 150 words or fewer. The work goes in files.
- Edit only the lines that need changing. Write only inside the repo. Unfinished work goes in `_meta/drafts/<version>/`.
- Done means I've looked at the result and it's committed. A bug's test fails before the fix counts.
- Ask before committing, pushing, publishing, deploying or spending money.
- If I correct the same thing twice, propose a guard (a hook, script or check), not another note.
- When a job ends, rewrite `_meta/memory/session-handoff.md` (NEXT and Still open) before anything else.

## Where the system doesn't fit

The kit was tested on paper only, against a book and a small SaaS app. When something doesn't fit this project, don't force it. Say what doesn't fit, propose the change, and once I accept, record it as a learning using `templates/learning.md`.
