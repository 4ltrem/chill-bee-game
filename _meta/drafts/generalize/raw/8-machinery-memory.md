# Machinery inventory: memory (session 3, step 1)

Reader: one Sonnet subagent, read-only, all 45 files in `_meta/memory/` (frontmatter in full, bodies partly; thinly described rows are provisional).

## Behaviour (14): keep, general form

| file | general form | Claude-specific wording to neutralize |
|---|---|---|
| ask-with-quiz-tool | Put open questions to the owner in the host's structured question tool, not a numbered text list (numbered options where there is no tool). | AskUserQuestion |
| cost-rules | Do mechanical work with scripts, not model turns; give agents only their slice; keep replies short; fresh session per milestone. | script names |
| diagnose-before-third-round | After two failed automated fix rounds on one goal, read the code and fix or brief one cause. | - |
| fix-needs-commit | Never report a bug fixed without the commit that changed its code; a green test is not a fix. | - |
| link-evidence-lines | Any "I checked/did X" cites file:line and commit. | - |
| look-before-done | Never call a visual change done on tests alone; compare a fresh render with the approved reference. | - |
| look-up-before-asking | Search the project's docs and decision log before asking; if they answer, apply and cite. | UI_DESIGN.md |
| model-routing | Small admin work goes to a cheaper model's subagent, never a model switch. | /model |
| no-hand-marked-done | Never hand-mark done or add test-only marks to pass a check. | - |
| no-select-string | Search with the host's search tool, not shell text-search cmdlets. | Grep, Select-String |
| one-folder-rule | One folder, one branch; a worktree only for parallel work, removed the day it merges. | worktree, main |
| prefer-bash | One shell dialect with standard Unix tools. | Bash, PowerShell |
| source-before-spec-item | Trace each task to the owner's own words; agent suggestions become checks. | - |
| spec-consistency | Before adding a spec item, search the spec for the same subject and fix contradictions in the same edit. | - |

## Behaviour + guard-backed (5)

| file | general form | guard |
|---|---|---|
| ab-comparison-page | Every choice with 2+ acceptable answers goes on the one comparison page; apply nothing until picked. | guard_shell rule 5 |
| drafts-folder | Unfinished work for later goes in a named repo folder, never temp; the handoff links it. | guard_shell rule 4 |
| edit-lines-only | Edit only the needed lines; no whole-file rewrite scripts. | guard_shell rule 2 |
| no-inline-python | No inline interpreter code; script by path. | guard_shell rule 1 |
| repo-only | Write only inside the project; moving/deleting outside needs a yes. | guard_shell rules 3, 4 |

## Guard-backed only (2)

| file | general form | guard |
|---|---|---|
| rex-runs-scripts | Long test/build/render scripts go through one runner role. | guard_shell rule 7 |
| usage-calibration | Log each agent run's cost to calibrate budgets. | budget_guard, log_subagent, log_session |

## Project fact (24): drop

bee-model, commit-email, compose-variants, course-milestones, demo-link-submissions, dev-mode-and-pacing, end-of-day-routine, french-house-style, future-tbd, gdd-review-decisions, generalize-universal, guide-playtest, itch-upload-rule, MEMORY.md (the package ships its own index), music-credit, no-pick-vote-after-playtest, pending-approvals, placeholder-visuals-0-3, scripted-shots, session-handoff (state; the rewrite habit lives in AGENTS.md), test-speed-fixes, ui-design-prefs, ui-vote-shots, variant-shots.

Guard rules with no memory: guard_shell rule 6 (run-owned folders) and rule 8 (link delete, L45); context_guard (described in AGENTS.md).

## Uncertain rows

- ab-comparison-page: the guard only blocks a new artifact; the rule is mostly tooling.
- no-select-string + prefer-bash: merge into one rule?
- one-folder-rule: only the worktree half generalises.
- end-of-day-routine: "don't commit/export unprompted; checkpoint commits allowed" is general.
- dev-mode-and-pacing: "all tunables in config" generalises.
- cost-rules / scripted-shots / compose-variants share "script before agent".
- session-handoff: ship "rewrite the handoff when a job ends" as a seed memory?
- rex-runs-scripts, usage-calibration: weak without a runner role or usage logging.
