# Critic fixtures

Known-bad inputs that prove the evaluators still catch what they are for. An evaluator that has never been shown
failing on a known error is not yet evidence of anything: a green check can be a check that cannot fail.

There are two kinds, one per half of the refine loop's evaluator.

## 1. Script fixtures (for `domain_check.py`)

One folder per rule, each holding the smallest input that breaks exactly that rule:

```
critic_fixtures/
  x1-long-line/            the folder domain_check.py checks (--root)
    sample.md              one line over the limit
    expect.json            {"rules": ["X1"], "blocking": true}
```

- Plant one error per fixture, so a fixture that stops failing points at one rule.
- `expect.json` lists the rule ids that must appear in a blocking row (or `"blocking": false` for an advisory rule),
  and the `domain_check.*` settings the fixture runs with (`"settings": {"x1": {...}}`).
- Keep a matching clean fixture (`x1-clean/`) that must produce no row, so a rule that fires on everything is caught too.
- The tests (`test_goal_loops.py`, class `DomainCheck`) run every fixture folder that has an `expect.json` and fail if an
  expected rule is missing. They cost no tokens; run them on every change to a rule.

## 2. Critic fixtures (for the `critic` role)

Inputs only a judgment can fail (clutter, tone, something hidden behind something else). Each fixture is a folder with
the input the critic sees (files, or a render folder) and an `expect.json` naming the rule ids the critic must report
as blocking rows:

```
critic_fixtures/
  critic-cluttered/
    render/                what the critic looks at
    expect.json            {"rules": ["R7"], "critic": true}
```

Running these costs tokens (one critic call each), so run them by hand: after changing the critic's role file or the
guide's critic rules, and before trusting a loop run that depends on the critic. A calibration script builds the
round-1 prompt with `refine_loop.critic_prompt(1, target, render, table)`, calls the critic once per fixture, and
requires a FAIL verdict with every expected rule in a blocking row. Keep the critic's last reply beside the fixture
(`last-verdict.md`) so a drift between runs can be read.

## Rules for planting

- Copy a real mistake when you have one (a past FAIL row is the best fixture); invent one only for a rule nothing has
  broken yet.
- Do not fix a fixture when a rule changes; change `expect.json`, so the history of what the rule catches stays visible.
- No real names, personal data or project secrets in a fixture: it is copied into every repo that installs the package.
