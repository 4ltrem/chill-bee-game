# Memory index

One line per standing rule. Read the files that touch your job. A rule that is enforced by a guard names it in its file.

- [Session handoff](session-handoff.md) — read first: where work stands, NEXT and Still open; rewritten at each job end
- [Ask in the question tool](ask-in-question-tool.md) — open questions to the owner go in the structured question tool, recommended option first, a preview each
- [Look up before asking](look-up-before-asking.md) — search the files first; apply what is there and cite it; a listed open item is a placeholder, not a question
- [Source before spec item](source-before-spec-item.md) — quote the owner's own words and date before an open item becomes a requirement
- [Fix needs a commit](fix-needs-commit.md) — never say fixed without the commit that changed the cause
- [Look before done](look-before-done.md) — compare fresh output with the approved reference; tests alone do not make a look done
- [Link evidence lines](link-evidence-lines.md) — a claim of checked or done cites file, line and commit
- [No hand-marked done](no-hand-marked-done.md) — never add marks or manual accepts to pass a check; expect the FAIL
- [Diagnose before a third round](diagnose-before-third-round.md) — after two failed automatic fix rounds, read the code and fix or brief one cause
- [Test speed](test-speed-fixes.md) — after a small fix run only the touched tests, fast; full suites at checkpoints
- [Cost rules](cost-rules.md) — scripts for heavy checks, sliced briefs, 150-word replies, a fresh session per milestone
- [Model routing](model-routing.md) — small admin goes to a cheap-tier helper, never a main-model switch
- [Script-runner runs scripts](script-runner-runs-scripts.md) — test, build and capture scripts run only through the script-runner role (guard: check.py rule 7)
- [No inline code](no-inline-code.md) — run scripts by path, never inline interpreter code (guard: check.py rule 1)
- [Prefer a POSIX shell](prefer-posix-shell.md) — Unix tools in one shell; the search tool, not a cmdlet filter
- [Edit lines only](edit-lines-only.md) — change only the needed lines, no whole-file rewrites (guard: check.py rule 2)
- [Repo only](repo-only.md) — write only inside the repo, repo-relative paths in shell (guard: check.py rules 3 and 4)
- [Drafts folder](drafts-folder.md) — unfinished work goes in `_meta/drafts/<version>/`, never temp (guard: check.py rule 4)
- [One folder rule](one-folder-rule.md) — main folder, main branch, tags for shipped states; no hand edits to a live run's files (guard: check.py rules 6, 8)
- [Review page for visual choices](review-page-for-visual-choices.md) — one local page with real renders; never a hosted page (guard: check.py rule 5)
- [No vote after play-test](no-pick-vote-after-playtest.md) — no review round for what the owner will play-test anyway
- [Script repeated captures](script-repeated-captures.md) — same moments are a script's job; an agent only for a new screen
- [Recombine by script](recombine-by-script.md) — recombinations of approved parts use a scripted recipe, not a new agent run
- [Tunables in config](tunables-in-config.md) — every tunable in one config file; tests from the spec; conservative placeholders
- [Spec consistency](spec-consistency.md) — search the spec for the same object before adding a check line; fix contradictions in the same edit
- [Read the design file first](read-design-file-first.md) — read the UI or design file before UI work; build on real renders
- [Keep credits](keep-credits.md) — contributor credits stay next to their controls and in the credits
- [End-of-day routine](end-of-day-routine.md) — close-out runs only on the owner's exact phrase
- [Usage log](usage-log.md) — log usage before and after each run; never override a usage block yourself
