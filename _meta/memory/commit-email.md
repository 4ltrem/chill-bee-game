---
name: commit-email
description: commits use the GitHub no-reply email; the private address makes GitHub refuse the push (GH007)
metadata:
  node_type: memory
  type: feedback
  originSessionId: 2e720123-8ae8-4331-88e7-b4f24c4c3296
  modified: 2026-12-07T07:54:15.582Z
---

Commits in this repo use `51710412+4ltrem@users.noreply.github.com` (the designer asked for it on 2026-12-07). This machine's repo config is already set to it.

**Why:** on 12/7 GitHub refused a push (GH007, email privacy) because the commit carried the designer's private email.

**How to apply:** on a new machine, or if a push fails with GH007, run `git config user.email 51710412+4ltrem@users.noreply.github.com` in the repo. Re-author only the unpushed commits; never rewrite pushed history.
