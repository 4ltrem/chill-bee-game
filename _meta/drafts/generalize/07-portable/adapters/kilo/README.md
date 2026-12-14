# Kilo Code adapter

`python -I install.py --target kilo --dest <repo>` installs the core, the floor, and generates `.kilo/agents/<role>.md` from `roles/*.md` (`description`, `mode: subagent`, `permission` from the role's `access`, `model` from `project.json` `models.<tier>.kilo` when set; Kilo needs `provider/model-id`, so leave it empty to inherit).

Kilo reads `AGENTS.md` natively and finds skills in `.agents/skills/` by default, so nothing else is generated. Kilo has no shell-command hooks: enforcement is the agent running `check.py` itself (AGENTS.md "Guards") plus the git pre-commit hook. See `CAPABILITIES.md` for the per-rule table.

Optional, user level (set by hand in Kilo's settings, not by the installer): turn off "Claude Code Compatibility" if a `.claude/` folder exists too, so skills aren't loaded twice.
