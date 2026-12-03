---
id: L00
title: "L00 · <what broke, one line>"
description: "<what broke, under 12 words>"
date: YYYY-MM-DD
cause: "<one of: Tests and checks: green but wrong | Agents working outside their brief | Cost blowups | Process and the human loop | Environment and platform | Context loss | Generated pages and artefacts | Our own tooling bugs>"
noticed: <owner | check | main-session | unknown>
prevention: <code | rule | open>
status: "<Code: the check and its test | Rule: the rule and where it lives | Open: what is missing>"
decisions: [<D ids, if any>]
---

# L00 · YYYY-MM-DD · <what broke, one line>

- **What broke:** {the visible symptom, with numbers: time, tokens, rounds}
- **How noticed:** {who or what saw it, and when relative to the cause}
- **Cause:** {the root cause, one or two sentences}
- **How fixed:** {the change, with the commit}
- **Prevention:** {the check, test or rule that now catches it. "open" until a check with its own test lands}

<!-- Rule: a fix with no check yet is prevention: open, with what is missing in status. When a check lands, change it to code (or rule) and name the check. Read _index.md, then only the matching records, before changing a loop. -->
