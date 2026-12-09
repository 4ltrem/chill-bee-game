# Sessions

One folder per working session, `<YYYY-MM-DD>-<first 8 of the session id>/`. Each holds:

- `decisions.md`: the day's decisions (`D<n>`, global across sessions), from [`_templates/decisions.md`](../../_templates/decisions.md). Committed.
- transcripts, subagent folders and manifests (if your tool has an exporter): kept local, not committed.
- `decision-comb.html`: the decision page rebuilt by `python -I _tools/decision_page.py` from every session's log.

The `end-of-day` skill creates and updates these. Nothing here is edited after the day it records, except `## Still open` in the newest log.
