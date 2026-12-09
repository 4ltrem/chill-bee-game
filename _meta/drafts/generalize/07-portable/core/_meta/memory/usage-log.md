---
name: usage-log
description: "Log plan or token usage before and after each agent run; never override a usage block yourself"
metadata:
  type: feedback
---

Log usage before and after each agent run, the main session included. When a usage guard blocks a launch (if your tool has one), offer the owner the options and never override it yourself.

**Why:** A run hit the hard usage limit mid-task, and the main session turned out to be most of the logged tokens once it was logged.

**How to apply:** Write a row to _meta/agent-runs.csv per run (the logging hook does it if your tool runs hooks; see CAPABILITIES.md). When the guard denies a launch, tell the owner what it said and wait.
