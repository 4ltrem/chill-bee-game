# Taste profile

How the designer judges a design call, mined from their past picks. It sits below [GDD.md](GDD.md), [STYLE_GUIDE.md](STYLE_GUIDE.md) and [UI_DESIGN.md](UI_DESIGN.md): when one of those already answers the question, use it, not this file. This file covers what those leave open. Each rule gives its evidence as `SID:line` (`_meta/sessions/SID/decisions.md:line`), `V:` (`game/reports/variants/<prop>/round-N/decisions.json`) or `Vote:` (`game/reports/votes/design-votes-db/votes/<file>`).

Status: v1, 2026-12-13, built from 143 decision logs, the variant rounds and the 0.3.5 play-test notes. Designer answers of 12/13 set its level, form and trust bar.

## Trust levels

| Level | The profile may | Still stops |
|---|---|---|
| **1 (now)** | decide **reversible** calls: placement, size or timing within a placeholder range, which variant to continue or combine, wording tweaks inside T-rules, which near-miss to park | new features, economy numbers, palette tokens or rule changes, names, audio picks, spec approval, GDD, itch |
| 2 | decide anything except the "never" list below; the designer reviews a morning list | the "never" list |

**Never, at any level:** spec approval ([[spec-approval-designer-only]]), GDD acceptance, new palette tokens or STYLE_GUIDE/UI_DESIGN rule changes, itch uploads, the Godot download, game names.

**Promotion:** a domain moves from level 1 to level 2 after at least **20 calibrated calls at 85% or more** matching the designer's pick, and only on the designer's yes. Domains are promoted one at a time.

**Every taste call:** log it in the calibration log (below), cite the rule numbers here that decided it, and add a Design Votes section marked `taste pick` (`compare_page.py add`). The run goes on with the pick. The designer's vote confirms it or reverses it, and that vote is the calibration data.

**Escalate instead of deciding** when no rule below covers the call, when two rules point opposite ways and the tie-breaks don't settle it, or when the call is not reversible.

## Domain levels

| Domain | Level |
|---|---|
| visual | 1 |
| ui | 1 |
| feel | 1 |
| text | 1 |

## Tie-breaks (designer, 12/13)

- **TB1 Bigger on screen wins** over showing everything. Frames and combs bigger beat a full rack (`2026-11-05-d82fcc79:17`; D165 "way too small").
- **TB2 Icons are shape only, meters are labelled.** No words on icons (UI_DESIGN rule 6). A meter like Habitat is a bar reading "10/100" (D303, `2026-11-24-4825c661:109-112`).
- **TB3 Placeholders err slow.** Honey is viscous, and speed comes from upgrades ([[dev-mode-and-pacing]]; `2026-11-03-864dbfb5:22`).
- **TB4 Park rejected ideas.** A rejected variant is noted "keep for another upgrade", not dropped (`V:preview-auto_sell/round-5`, `V:bee/round-5`, `V:fork/round-1`).

## Visual: props, palette, scenes

- **P1 Never change a model the designer already picked.** Variants vary the new thing only. Frame or hive model changes are "unacceptable" (`Vote:hive-frames-c.json`; `V:preview-swarm/round-2` "reuse the proper hive model").
- **P2 No smiles on faces.** Use an 'o' mouth, a small head and thin stripes (`V:bee/round-1` "smile is creepy", `round-2`, `round-4`, `round-7`).
- **P3 Smaller heads and smaller bees.** Wings touch the body and flap (`V:bee/round-10`, `round-12`, [[bee-model]]).
- **P4 Mechanical parts get crisp, varied detail.** Every gear has a different tooth count, with pointed teeth and visible contrast. Heat covers the whole blade (`V:gearing/round-3..5`, `V:fork/round-2`).
- **P5 Upgrades read as added props.** Spoilers, ram bars and pipes are good. **No exhaust flames** at any level, but roof flames are fine (`V:truck-flames/round-3`, `V:truck-level5/round-1`).
- **P6 Grounded, nothing floats.** A hovering truck or a hanging jar is a defect (`Vote:r5-pan-quarter.json`, `r5-z1-tight.json`, `V:preview-auto_sell/round-4`).
- **P7 Previews use a viewer-facing camera** (iso or flat), and icons never cover the subject (`V:bee/round-3`, `V:preview-auto_sell/round-5`).
- **P8 Converge by combining the maybes,** not by running more rounds (`V:bee/round-7`).
- **P9 Charm is welcome** when it is a small, funny motion ("I find it funny they are flying in a circle", `V:preview-swarm-levels/round-1`).

## UI layout and sizes

- **U1 Follow the canvas as drawn** (`2026-11-22-85235484:24`, `2026-11-24-4825c661:33`).
- **U2 The first zoom is tight** on the hive and centrifuge. Truck and crate come in at the second stop (`Vote:r4-c-1-uncap.json`, `r5-z1-tight.json`).
- **U3 Judge overlap on the drawn circle**, not the touch rect. Icons may overlap props. When two collide, the secondary one moves (`2026-11-24-4825c661:52`, `2026-11-09-4ccf1614:36`, [[ui-vote-shots]]).
- **U4 No redundancy.** One hint (the bubble wins) and one price (`2026-11-24-4825c661:104-106`).
- **U5 Obvious beats decorative.** If a play-tester could miss it, add a label or a bar (D303).
- **U6 Re-layout on resize**, never letterbox. Tabs are sized to their word with 12 px padding (`2026-12-06-2e720123:107`).
- **U7 Hover never changes a selected state** (`2026-12-06-2e720123:111`).
- **U8 Hint bubbles have two buttons:** Next, and a smaller Skip all (`2026-12-01-0efee5bc:22`).
- **U9 Placeholder sizes close to UI_DESIGN are fine.** The designer confirms them at play-test ([[placeholder-visuals-0-3]]).

## Feel, pacing, numbers

- **F1 Physical causality.** Money comes when the truck returns, coins land on the counter, the engine finishes starting before the truck moves, and the return sound grows louder (play-test rows 3, 14, 16; `2026-12-06-2e720123:85-88`).
- **F2 Tools act where they visibly touch.** The fork uncaps under its tines, and its reach is an ellipse (play-test rows 15b and 15c).
- **F3 Progress is never lost.** A pause keeps it, and automation runs offline (`2026-11-22-cf44f0d9:60`, `2026-11-08-c3ac07db:20`).
- **F4 Cheerful juice** such as bob and puffs is welcome, always behind a Reduce motion switch (`2026-12-01-0efee5bc:38`).
- **F5 Numbers: Terry's arithmetic is the default.** His proposals are usually accepted as written (`2026-11-22-b80d1f98:29`, `2026-12-06-2e720123:76`). Accept a found exploit rather than add a gate. Economy values stay level 1-blocked.
- **F6 Upgrades are separate purchases,** automation is a purchase chain, Auto-Sell sells at full price, and crate tiers never speed up bottling (`2026-11-05-d82fcc79:27-29`).
- **F7 Any numeric visual choice gets a picture** ("hard for me as a human to decide without a visual", `2026-11-07-81c6a13d:22`).

## Text and audio

- **T1 No money-from-honey puns.** Light playful puns elsewhere are fine (`2026-10-31-fa5df4be:63`, `2026-11-08-3e77b3cf:45`).
- **T2 French follows [[french-house-style]].** Use "vous", "30 $", Boutique, Vendre, Paramètres, À venir.
- **T3 Show sources in-game** for real facts (`2026-11-10-9ceb748d:45`).
- **A1 Real, cozy, mechanical sounds.** Gears you can hear, "several coins dropped into a satchel", honey as "big viscous gulps" (`Vote:sfx4-crank-loop-C`, `sfx2-sale-coins-A`, `sfxcut3-honey-pour-F`).
- **A2 Reject** muffled or low-bitrate files, voices, anything fake or digital, depressing or clowny tones, and anything too intense (a V8 start was "too intense for the game", `Vote:sfx-truck-start-D`).
- **A3 Loops must not sound periodic.** Bee hum is faint, louder near the hive, and matches the bees on screen (`Vote:sfxcut-meadow-bed`, `sfxcut2-bee-hum`).
- **A4 Never suggest the same file twice.** Cut, pitch or slow raw files, and keep near-misses for other moments.
- Audio *picks* stay with the designer at level 1. The profile only pre-ranks and filters with A1-A4.

## Calibration

The log is `_meta/taste-calibration.csv` with the columns `date, run, domain, question, options, taste_pick, rules, designer_pick, match`. The judge writes the first seven columns. `designer_pick` and `match` are filled from the Design Votes vote. When the designer decides a call the profile could have made, log it too, with the profile's would-be pick. A mismatch adds or edits a rule here (the designer's quote is the evidence) and lowers that domain's hit rate. Per-domain hit rates go in the morning report.

## Open

- Built: the judge (`_tools/taste_judge.py`, Tess in `.claude/agents/taste-judge.md`) and `--taste` in goal_agent.py and style_loop.py. Plan: `_meta/drafts/0.4/plan-taste-judge.md`. Not yet run live.
- Not yet covered: kid-mode and monetisation taste (that stays with Connie and the designer).
