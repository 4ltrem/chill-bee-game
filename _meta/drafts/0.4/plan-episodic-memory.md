---
author: orchestrator
type: plan
status: draft
description: A recall tool and skill that let a session look up what happened in past sessions (decisions, designer words, commits, what was tried) from the committed decision logs and the local transcripts (future-tbd item 1)
---

# Plan: episodic memory (recall past sessions)

Written overnight 12/8 from `_meta/memory/future-tbd.md` item 1. The designer has not yet agreed on its shape: the open questions below come before the run.

## Goal and done

As the designer, I want a session to answer "what did we do about X / when did I decide Y / did we already try Z" from past sessions, with dates and pointers, so that I don't re-explain history and the agent doesn't re-derive or contradict an earlier decision.

Today a session knows only the short facts in `_meta/memory/` and whatever it greps by hand. The history is already on disk:
- **Committed** (both machines, through git): 56 `_meta/sessions/*/decisions.md` logs (D1-D344, parsed by `_tools/decision_page.py:31-53`), 71 learnings records, and the commit messages.
- **Local** (gitignored, synced by Syncthing per `_meta/sessions/.stignore`): about 200 exported `session.jsonl` transcripts, their `subagents/`, and `_meta/sessions/runs/`. `_tools/session_digest.py:18-53` already pulls the designer's messages, quiz answers and the assistant text each one answers.

Acceptance criteria:
1. `python -I _tools/recall.py QUERY [--since YYYY-MM-DD] [--limit N] [--source decisions,learnings,commits,sessions]` prints up to N hits (default 10), newest first within equal score. Each hit has its date, its kind, a one-line excerpt and a pointer:
   - decision: `D<n>` plus the session folder;
   - learning: the `L<n>` file;
   - commit: the short hash;
   - session: the folder plus the transcript's timestamp.
   It uses the standard library only and no network.
2. **Committed sources always work.** Decision entries (every `- Label:` field), learnings records and `git log` subjects and bodies are searched on any machine, with no transcript present. On a fresh clone, `recall.py "Godot 4.2.1"` finds the L58 and L71 records and the commits that name it.
3. **Local sessions when present.** For each exported session, a gitignored `episodes.jsonl` index beside its transcript holds one line per designer turn: the UTC time, the assistant text it answered, the designer's words or quiz answer, the files the next turns edited (Edit/Write paths), and the commits they made (`git commit -m` subjects from Bash calls). `recall.py` searches these when they exist and says `sessions: N indexed, M without an index` when some are missing.
4. **Built at export, rebuildable.** `export_session.py` writes or refreshes `episodes.jsonl` for each session it exports. `python -I _tools/recall.py --reindex` rebuilds every missing or stale index (stale = transcript newer than index), so the second machine can build its own from Syncthing'd transcripts.
5. **Private stays local.** `episodes.jsonl` is gitignored, and `_tools/end_of_day.py:24` `NEVER_STAGED` refuses it. recall.py never writes into a committed file.
6. **A `recall` skill.** `.claude/skills/recall/SKILL.md` triggers on "recall", "what did we decide about", "did we try", "when did", "/recall". It runs `recall.py`, reads only the pointed-to lines (a D-entry, a learnings file, `git show --stat <hash>`, or ±20 lines of an index), and answers in at most 150 words with each claim's pointer ([[link-evidence-lines]]). It never reads a whole transcript.
7. **Routed.** One row in the AGENTS.md "Route by task" table ("asked what happened in a past session" → the `recall` skill), one row in `_tools/CONTEXT.md` (Records), and future-tbd item 1 marked BUILT with its commit.
8. **Speed.** On this machine (about 200 transcripts), a recall over all sources finishes in under 5 s with indexes present. The time is printed on the last line.

Out of scope: syncing transcripts (item 3, Syncthing already carries them), any LLM call or embedding, and changes to the dream or end-of-day skills beyond the index line in export.

### Open questions (for the designer, in AskUserQuestion, before the run)

1. **Biggest: should each session also get a short committed summary?** One paragraph per session ("episode": what was asked, tried, decided, left open) would let recall work on any clone at the same depth as on this machine.
   - Against: it costs a model call per session (about 200 to backfill), and it is derived from transcripts, which the 11/01 decision kept out of git because they hold everything read. A summary is much less, but it is still the reasoning.
   - Without it, this plan gives full depth only where transcripts are (both machines via Syncthing) and decisions-level depth elsewhere.
2. Should recall run on its own at session start? For example, the `next` skill could print the 3 hits for the picked job, or a hook could add them. The alternative is on demand only. This plan builds on demand; automatic adds context to every session ([[cost-rules]]).
3. Should subagent and `runs/` transcripts (Quinn, Patricia, goal-agent steps) be indexed too? They hold what was tried, but not the designer's words. This plan indexes the main session only, with subagent final reports as a possible second checkpoint.
4. Is "designer turn" the right unit? The alternative is one entry per commit, which is coarser but always tied to evidence.

## Read first

- `_tools/session_digest.py:18-53`: `lines()`, the transcript walk to follow. It skips `isSidechain` entries, pairs each designer message with the assistant text before it, and catches quiz answers (`ANSWERED`, `:15`). Import `ANSWERED`, but write the walk in recall.py: `lines()` returns no tool calls (task B1).
- `_tools/export_session.py`: `:58-75` `main()`, `:78-82` `stale()`, `:85-108` `export()`. The index call goes after the manifest write at `:103`.
- `_tools/decision_page.py:31-53`: `parse()` returns decisions with fields. Import it for the decision source. `HEADING`/`FIELD` are near the top of the file.
- `_tools/end_of_day.py:24` (`NEVER_STAGED`) and `:58-70` (`prep`, which runs the export).
- `.gitignore:1-9`: the sessions rules. Add `_meta/sessions/*/episodes.jsonl` there.
- `_meta/sessions/.stignore`: Syncthing syncs transcripts only. Whether the index syncs or is rebuilt per machine (criterion 4 assumes rebuilt) is decided here.
- `_meta/sessions/2026-12-06-2e720123/decisions.md:1-14`: the log format and its frontmatter.
- `_tools/test_generate.py:721-760`: the decision_page tests (temp-dir root pattern to copy for recall's tests).
- A transcript's shape: `_meta/sessions/*/manifest.json` `entries_by_type` (assistant, user, attachment, ...). The tool-use content parts carry `name` (`Edit`, `Write`, `Bash`) and `input` (`file_path`, `command`).
- `.claude/skills/next/SKILL.md` and `.claude/skills/dream/SKILL.md`: the skill format. Dream also reads the decision logs (`:27`). Recall must not duplicate dream's job (proposing memory edits); it only answers questions.
- Learnings: L13 (a repeated label overwrote kept transcripts, so the index file name is fixed and per-folder) and L60 (a gate off on the second machine, so test `--reindex` on a folder with no index).
- [[no-inline-python]], [[repo-only]], [[link-evidence-lines]], [[cost-rules]].

## Tasks

| Task | File(s) | Change | Owner | Proves it |
|---|---|---|---|---|
| A1 | `_tools/recall.py` (new) | Criteria 1, 2, 8 for the committed sources:<br>- Sources: decisions via `decision_page.parse`, learnings by frontmatter + body, commits via `git log --format=%h%x1f%ad%x1f%s%x1f%b --date=short`.<br>- Scoring: lowercase word overlap, with exact phrase ×3 and backticked code names ×2.<br>- `--since`, `--limit` and `--source` filters, and the output format of criterion 1.<br>- Stdlib only, `sys.stdout.reconfigure(utf-8)` as `session_digest.py:57`. | general-purpose subagent | `python -I _tools/test_recall.py` |
| A2 | `_tools/test_recall.py` (new) | Tests for A1 in a temp root (copy the `test_generate.py:721` pattern) plus a temp git repo for commits. See Proof 1-2. | general-purpose subagent | same |
| B1 | `_tools/recall.py` | Criteria 3, 4, 5 (reader side):<br>- the `sessions` source reads `*/episodes.jsonl`;<br>- `--reindex` builds missing or stale ones with `build_index(folder)`. It walks `session.jsonl` once, in recall.py itself: `session_digest.lines()` returns only `(minute, kind, text)`, so it can't tie later edits to a turn. The walk copies its filters (sidechain skip, `<`-prefixed and interrupt lines, `ANSWERED`, the truncation) and collects tool_use parts into the current turn (Edit/Write `file_path`; a Bash `command` containing `git commit` → the `-m` subject);<br>- the indexed/missing count line. | general-purpose subagent | `python -I _tools/test_recall.py` |
| B2 | `_tools/test_recall.py` | Index tests: a fixture `session.jsonl` with 3 designer turns, one Edit, one commit. See Proof 3-5. | general-purpose subagent | same |
| B3 | `_tools/export_session.py` | Criterion 4: add the `sys.path.insert(0, ...)` line from `_tools/end_of_day.py:19` (under `python -I` the script's folder is not on the path, so `import recall` would fail and the try/except would hide it). After `:103`, `recall.build_index(dest)` inside try/except that prints `index: FAILED <error>`, so a broken index never fails an export but is never silent. Print `index: N turns`. | general-purpose subagent | `test_recall.py`'s export test (patches both `export_session.project_dir` and `export_session.ROOT` to temp folders) |
| B4 | `.gitignore`, `_tools/end_of_day.py`, `_meta/sessions/.stignore` | Criterion 5: the ignore line, `episodes\.jsonl` in `NEVER_STAGED`, and an `episodes.jsonl` line in `.stignore` (each machine builds its own, criterion 4). | general-purpose subagent | `git check-ignore -v _meta/sessions/x/episodes.jsonl`; `test_recall.py` imports `end_of_day.NEVER_STAGED` and asserts it matches |
| C1 | `.claude/skills/recall/SKILL.md` (new) | Criterion 6. Copy the frontmatter shape of `next/SKILL.md`. Steps: run, read the pointers only, answer with pointers. Pitfalls: never open a whole transcript, and never present a hit as a current decision when a newer D-entry supersedes it (show both dates). | main session (the skill text is short) or general-purpose | run it once (Proof, real entry point) |
| C2 | `AGENTS.md` (route table, one row), `_tools/CONTEXT.md` (one row), `_meta/memory/future-tbd.md` (item 1 status) | Criterion 7. Edit only these lines. | general-purpose subagent (Haiku) | `python -I _tools/links.py`, `python -I _tools/consistency.py` |

Interface pinned for parallel work:
- `recall.search(query, root=None, since=None, limit=10, sources=None) -> list[dict]`, each dict with keys `date, kind, excerpt, pointer, score`.
- `recall.build_index(folder: Path) -> int` (turns written).
- The index line keys are `ts, asked, said, files, commits`.

Pitfalls:
- `session_digest.lines()` truncates (`said[-900:]`, `t[:700]`). That is fine for an index, but keep the truncation, so an index never holds a whole pasted file.
- Transcripts can be 2-4 MB each. Stream line by line, as `lines()` does, and never `read_text()` a transcript.
- Dates: decision logs use Toronto dates, transcripts use UTC (`session_digest.py:7`). Show the source's own date and don't convert.
- Commit search runs `git log` once per call, not per hit.

## Checkpoints

1. **Committed recall** (A1, A2 in parallel). Check: `python -I _tools/test_recall.py` passes, and `python -I _tools/recall.py "mutation budget"` lists L69 and its D-entry. Commit `recall.py: search decision logs, learnings and commits (future-tbd 1)`.
2. **Session index** (B1, B2, B3, B4; B1 waits for checkpoint 1 because it shares `recall.py`; B3/B4 run in parallel with B1/B2). Check: `test_recall.py` and `python -I _tools/py_tests.py` pass, `python -I _tools/recall.py --reindex` reports about 200 sessions indexed and the time, and `git status` shows no `episodes.jsonl`. Commit.
3. **Skill and routing** (C1, C2 in parallel). Check: `links.py`, `consistency.py`, and the skill run once (Proof). Commit.

## How to run it

- **Before anything:** the designer has answered the open questions. If question 1 is "yes, summaries", stop: this plan needs a fourth checkpoint (summary writer, backfill cost estimate) planned first.
- The lead (main session) reads the whole plan and writes no code.
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only, the pinned interface, the quality bar ([[edit-lines-only]]), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the checks, commits and updates **Progress**. Commits go on `main` ([[one-folder-rule]]), through the pre-commit gate, never `--no-verify`. Stage by path.
- Tooling tests run by path with `python -I` ([[no-inline-python]]). No Godot is involved.
- Anything unplanned is written into this plan before anyone builds it. Something that breaks gets an L-number record.
- If the context is half full after a checkpoint, write the next one into **Progress** and stop for a fresh session.
- After the last checkpoint: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open), commits it, and tells the designer to `/clear`.

## Proof

| # | Test (in `_tools/test_recall.py`) | Breaking edit that must make it fail |
|---|---|---|
| 1 | `test_decision_fields_are_searched_and_pointed`: a temp decisions.md with D7 whose `Why:` holds the word → hit kind `decision`, pointer `D7 · <folder>` | search only the heading title, not the fields |
| 1 | `test_limit_and_since_filter`: 3 hits, `--limit 2` → 2; `--since` after the oldest → the oldest is gone | ignore `since` |
| 2 | `test_commit_bodies_are_searched_without_transcripts`: temp git repo, a word only in a commit body → hit kind `commit` with short hash, and no sessions folder exists | drop `%b` from the log format |
| 2 | `test_learnings_are_searched`: temp `_meta/learnings/L09-x.md` → pointer `L09-x.md` | skip the learnings source |
| 3 | `test_index_pairs_designer_words_with_the_question_and_edits`: fixture transcript → 3 lines; line 2 has `asked` text, `said`, `files: ["a.py"]`, `commits: ["fix x"]` | drop the tool_use pass (files empty) |
| 3 | `test_sidechain_turns_are_not_indexed` | remove the `isSidechain` skip |
| 4 | `test_reindex_builds_missing_and_stale_only`: one fresh, one missing, one older than its transcript → 2 rebuilt | treat every index as fresh |
| 4 | `test_export_writes_the_index_and_survives_a_broken_one`: stub a raising `build_index` → export still writes manifest | remove the try/except |
| 5 | `test_never_staged_refuses_the_index`: `end_of_day.NEVER_STAGED.search("_meta/sessions/x/episodes.jsonl")` | drop `episodes` from the regex |
| 8 | `recall.py` prints `in N.N s`; the lead's real run must show < 5 s | (timing, not a code test) |

- **Whole build:** `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.
- **At the end:** apply each breaking edit, confirm its test fails, then revert it with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, check the actual files, not the subagents' reports ([[fix-needs-commit]]).
- **Real entry point:** in a fresh session the designer types `/recall when did we pick the bee model` and gets D-entry and commit pointers (the 12/4 pick, `bee-model` memory) in at most 150 words, with no whole transcript read. Then `/recall` on something never discussed returns "no hits" rather than a guess.

## Plan review (12/8, fresh subagent)

Five findings, all written into the plan above:
- `export_session.py` needs the `sys.path` line, and a failed index prints rather than hiding (B3).
- `lines()` can't pair tool calls with a turn, so the walk is one pass inside recall.py (B1).
- `.stignore` excludes the index (B4).
- The export test patches `ROOT` too.
- The count is 56 logs, not 57.

## Progress

