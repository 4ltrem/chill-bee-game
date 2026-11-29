---
author: orchestrator
type: draft
status: applied 2026-11-26 (designer: "wrong + stale"); weekly-usage readings in Unclear left as written except 47% -> 44% on 11-22; PDF rebuilt (33 pp)
description: Fact-check of audit.md against data.md (regenerated today), data/*.csv, git, team.md and the API price table
---
# Audit fact-check, 2026-11-26

Checked by hand (budget guard at 97% blocks agents). `audit_data.py` re-run first: data.md moved by one run only (993 -> 994), so the errors are in audit.md's prose and tables, not in the data.

## Wrong

| # | audit.md | Says | Source says | Fix |
|---|---|---|---|---|
| 1 | l.25, l.232 | a goal-agent run costs $6.51-$10.72 | `run-cost.csv` rows are per day, not per run. $6.51 is only 0.1.4's first day. Per run: 0.1.4 $16.47 (6.51 + 9.96), 0.2 $7.78 on 11-09 (+$8.60 re-runs 11-21/22), 0.3 $8.44, 0.3.1 $10.72, 0.3.2 so far $3.51 (11-23/24 rows only) | "$8.44-$16.47" (0.3 to 0.1.4) |
| 2 | l.264 | "stops rose from 8 to 20" between 0.2 and 0.3 | 0.2 had 13 stops (8 is 0.1.4) | "from 13 to 20" |
| 3 | l.190 | 33% -> 47% is "two days' share in one" | 14 points = one day's share (100/7 = 14.3) | "a full day's share" (and see #9) |
| 4 | l.318 | mutations passed half the test count at 0.1.4 | 0.1.4: 87/178 = 49%; first above half is 0.2.0 (136/208) | "at 0.2.0" |
| 5 | l.374 | "On 0.3, 19 stops" | 20 stops (19 classified) | "20 stops (19 classified, section 7.2)" |
| 6 | l.481 | 11-22 busiest day, 59 commits, 17 game | daily.csv: 60 (17 + 43); 11-23 now busiest with 68 (21 + 47), and the chart shows it | update both |
| 7 | l.462 | 34 findings across six versions | data.md now itemises seven (0.3.1 adds 7): 41 | "41 across seven" |
| 8 | §1.2 l.64, §3.3, l.540, l.550 | Oscar the operator as current crew, "not yet measured", "use the operator session" | operator retired 2026-11-23 (L55) | mark retired, drop rec. 3's operator half |

## Stale (true on 11-22, now outdated)

- l.9, 11, 15, 17: "data as of 11-22", 765 runs, 319 commits (git: 318 at `v0.3.0`), 234 tests / 181 mutations, seven versions, L1-L52. Now: 994 runs, 249 tests / 215 mutations at 0.3.1, 60 learnings (L53-L60 missing from §6, Appendix A and the §6.5 week table, which data.md now has as 8 for week of 11-23).
- §3.1 totals (720 runs, 1,152M, 78.7%) and the summary's "1.15 billion, 79%, 311M" come from the 11-22 run log; §3.7 uses 11-26 transcripts (1,525M orchestrator). Two different dates side by side.
- l.365 "about 20 of the 50" (52 at the time).
- l.236 "27 days with logged runs": data.md says 28.

## Unclear

- l.190 / l.215: weekly readings in `daily.csv` (max per day) give 11-04 = 39%, 11-21/22 = 21% / 44%; the audit says 33% -> 47% on 11-04 and 8% -> 47% (46% on 11-22). Possibly UTC vs local day; not settled by the CSV.

## Checked and correct

§3.1 and §3.2 arithmetic, §3.7 table sums and shares ($730.25, 80.0%, $146 agents, ~$290 Sonnet saving), API prices (match the claude-api price table), Martin's 39,232 / 234,632, §4.1 0.1.4 table and 625k/goal, §4.5 table vs data.md, tokens per game line and findings per k lines, goal-run table, §6.1/§6.2 counts (52 each), Rex $0.44 / 122 runs.
