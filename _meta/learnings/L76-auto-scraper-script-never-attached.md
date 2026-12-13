---
id: L76
title: "L76 · 0.4 C3: the auto-scraper's script was never attached, so it never ran"
description: "auto_scraper.gd attached to no node; the 0.4 auto-scraper never scraped"
date: 2026-12-13
cause: "Green checks, wrong result"
noticed: orchestrator
prevention: open
status: "Open: contract_check.py should FAIL when a script with a class_name is looked up as that class (find_child ... as X) but no scene attaches it; until then, every new machine gets one test that runs it inside main.tscn"
---

# L76 · 2026-12-13 · 0.4 C3: the auto-scraper's script was never attached, so it never ran

- **What broke:** in the shipped 0.4 code `game/scripts/auto_scraper.gd` was attached to no node: neither `props/auto_scraper.tscn` nor the `AutoScraper` instance in `main.tscn` (:372) had a `script =` line. `main.gd:143` cast the node `as AutoScraper`, got null and skipped it, so buying the auto-scraper showed the prop and gave the yield bonus but no frame was ever scraped.
- **How noticed:** 12/13, the designer asked to fix the "broken now" rows of the node audit (`_meta/drafts/0.4/node-follow-audit.md`, row 2: the head looked up `Head`, the node is `ScraperHead`). Patricia's new test `t_combs_scraper_head_follows_frame` failed with "Nonexistent function 'advance' in base 'Node3D'" (`_runs/20261213-174850`); the node had no script.
- **Cause:** four gaps lined up. (1) Split ownership: the spec gave Bob the scene ("instanced on the hive in main.tscn") and Patricia the script; props carry no scripts by contract, and no brief said "attach the script". (2) Silent fallback: the `if _auto_scraper != null` guard had no warn_once. (3) Checks saw names, not behaviour: contract_check found the `AutoScraper` node (0 unresolved); the goal board marked T3.1 done on Long Fork test names (`game/reports/goal/0.4/blackboard.md:3302`); no test made a scraper pass happen in `main.tscn`. (4) No shot of the scraper moving before 0.4 was called done ([[look-before-done]]).
- **How fixed:** `main.tscn` gets the `auto_scraper.gd` ext_resource and `script =` on the AutoScraper node; the head lookup is `ScraperHead` and the sweep follows the scraped frame's bar; `t_combs_scraper_head_follows_frame` runs a pass in main; `t_fork_post_auto_yield_bonus` slows the live pass (marked cheat) since owning the scraper now really scrapes.
- **Prevention:** open. Planned code: contract_check.py FAILs on a class looked up by cast with no scene attaching its script, and a null cast of a required machine warns once. Rule until then: a goal that adds a machine is not done without a test that makes it act inside `main.tscn` and a fresh shot of it acting.
