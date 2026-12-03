# 04 - Learnings: the breaks, in general form

67 learning records (L1-L67, `_meta/learnings/`) merged into general lessons. Each lesson: what to know, the check that prevents it, and the source IDs. Per-record notes are in [raw/3-learnings.md](raw/3-learnings.md) Part 1.

## Theme counts (recounted 2026-12-02, one primary theme per record)

| Theme | Records | Count |
|---|---|---|
| A. Tests that lie (green, wrong) | L9 L14 L15 L16 L18 L19 L22 L34 L39 L41 L44 L46 L50 L51 L52 L59 L61 L62 L64 L67 | 20 |
| B. Agent drift (outside the brief) | L10 L12 L21 L31 L33 L43 L47 L49 L54 L58 L65 | 11 |
| C. Cost blowups | L3 L4 L11 L17 L32 L40 L42 L53 | 8 |
| D. Human-in-the-loop friction | L5 L8 L23 L25 L27 L29 L30 L57 | 8 |
| E. Environment and platform (Windows, second machine) | L24 L36 L37 L38 L45 L48 L60 | 7 |
| F. Context loss | L1 L13 L55 | 3 |
| G. Generated pages and artefacts | L6 L7 L20 | 3 |
| H. Process and structure | L2 L63 L66 | 3 |
| I. Our own tooling bugs | L35 L56 | 2 |
| Game-only (appendix) | L26 L28 | 2 |
| **Total** | | **67** |

Reclassifications are from [00-notes.md](00-notes.md): L6, L7, L20 → G; L35 → I; L52 → A (secondary: spec gaps); L60 → E. Prevention status across all 67: 9 still `open` (L28, L36, L37, L38, L57, L61, L63, L66, L67; raw/3 Format).

**The headline:** almost a third of all breaks were checks that passed while the result was wrong. The second largest group is agents doing more than their brief. Both grow with automation; neither shows up until a human looks.

---

## A. Tests that lie

**A1. Tests check what is stated, not what was approved.** Numbers pass while the look, the reading or the experience is wrong.
- Check: compare fresh output with the owner's approved reference (a pick-match step by the critic); one critique round per builder change; hands-on review at each step.
- Sources: L9 (wrong three times while green), L22 (a saved snapshot overrode new defaults; tests didn't read it), L52 (shipped green with four play-test problems).

**A2. A test that never failed may not test anything.** Require it to fail on the current version first; plant named faults and expect named tests to catch them; a catch by an already-red test is broken, not caught.
- Check: fail-first gate; mutation runs with an expected-test list; a search string matching 0 times shows BROKEN.
- Sources: L15, L16 (one update order tested, old rule passed), L18, L19 (a skipped test "passed"), L50.

**A3. Tests that don't run look like tests that pass.** Hand-kept registries, fast-mode skips and parse errors silently drop tests.
- Check: registry check in pre-commit (every test listed, every listed name exists); an unknown name in "only" mode exits 1; a parse error stops the run before the suites.
- Sources: L19, L59, L53 (parse error made every suite time out).

**A4. Progress claims must come from evidence attached to each item, not from labels, IDs or groups.** IDs repeat across specs; groups overstate; old marks credit new work.
- Check: each item's evidence is its own marked tests; marks name a version; an unversioned mark counts only if version history dates it after the spec.
- Sources: L34, L51, L62, L63 (done-ness that could never be true for set-aside items).

**A5. Read the newest result, not the newest full log.** Partial re-runs after a full run must be laid over it.
- Check: result reader merges newer partial logs over the latest full one.
- Sources: L44.

**A6. A timeout is not a failure.** A flat timeout on a growing suite fails green runs; treating it as FAIL spends fix rounds on code with no bug.
- Check: timeout scales with test count (floor and cap); a timeout or a non-own failure is re-run once alone, then the run pauses with no fix round.
- Sources: L41, L14 (an alarm compared two counters with different definitions).

**A7. Checks verify truth but not completeness.** An untouched doc contradicts nothing.
- Check: every top-level file/folder must have a row in the maps; the doc auditor has a coverage pass.
- Sources: L46.

**A8. Vague specs make the test and the work measure different things.** "Widens", "faster" with no named quantity.
- Check: spec lint warns on change words with no key, name or number; a test reads the value the code acted on.
- Sources: L64, L52 (spec stated old behaviour wrongly; spec fact-check before build).

**A9. Copy-pasted test flows break in every copy when the flow changes.**
- Check: one shared helper per flow step; no literal indexes or sizes; an impact search lists tests touching each change.
- Sources: L39.

**A10. A fast "run only the named tests" rule fits a small fix, not a structural one.** Structural changes (layering, ordering, reparenting) need the whole suite first. *Prevention open.*
- Sources: L67.

**A11. Every wait loop in a test needs a finite bound that ends in a failing check.** *Prevention open.*
- Sources: L61.

## B. Agent drift

**B1. A rule that lives only in memory or a brief gets bypassed.** Turn it into a hook or a script default.
- Check: the shell guard refuses the runner's scripts outside the runner; brief text asserted by a test.
- Sources: L21 (974k tokens), L17, L36 (cluster 6).

**B2. One failure, one owner.** Parallel owners collide; alternating owners ignore replies naming the real one.
- Check: one code owner per fix round; a scope check lists files changed outside the owner's folder; the next round goes to the owner a reply names.
- Sources: L12, L54.

**B3. Fixers guess at failures they can't see.** Ask for a one-line diagnosis instead.
- Check: a diagnosis rule in every fix brief; "diagnosis needed" routes to the test's author.
- Sources: L47.

**B4. A fixer on the live product breaks what the owner picked.** Sandbox, guard locked items, gate each turn, undo a failing turn.
- Check: sandbox copy + guard + baseline gate (pattern 7).
- Sources: L43, L31 (a brief relaxed a style rule; parts drifted apart).

**B5. Briefs carry only the rows about the files this step changed, with a turn cap.**
- Check: rows in scope by changed file; turn caps (15 fix, 30 build).
- Sources: L33, L65 (keyword matching dragged in deliberately failing tests).

**B6. Check a spec number against the approved reference before adding it.** Otherwise agents distort the result to meet it.
- Check: spec-consistency rule; later spec lint and fact-check.
- Sources: L10.

**B7. Detect markers by pattern, not substring.** A mention of a tag is not the tag.
- Sources: L49.

**B8. A plan that names a tool flag checks it against that tool's help for the pinned version.** Unknown flags may be ignored silently.
- Sources: L58.

## C. Cost blowups

**C1. Unbounded spend hits the hard quota mid-run.** Guard launches by each agent's average cost against the short window and the week's pace; pause and resume, never skip.
- Check: budget guard hook.
- Sources: L3.

**C2. Cap turns and ban side-quests in fix briefs.**
- Check: "do not run the suite" in every fix brief; turn caps; a test asserts both.
- Sources: L11, L33.

**C3. Running everything every step is the hidden cost.** Wall time was 20× agent time; a step was 30-60 min with ~10% agent work. Own tests first, then impacted tests by changed file, one full gate at the end, reused if fresh.
- Check: impact map with cached test index; "own first"; final full suite.
- Sources: L4, L40, L42, L53 (cluster 1, six rounds of fixes).

**C4. Mechanical jobs at model prices.** Recombining seen parts, sweeping numbers: write a script.
- Check: recipe script; shelf rule that a recombine-only round is a recipe.
- Sources: L32.

**C5. Agents re-discover the codebase every run.** Paste a code map slice and recipes into briefs.
- Sources: L53.

**C6. Speed settings belong in code defaults, not in memory.** The fast flags were forgotten 4-5 times. *Default-fast still not built.*
- Sources: L17.

## D. Human-in-the-loop friction

**D1. A completion condition the human must satisfy never comes true.** Conditions hold only what the agent can do; human steps are stops.
- Sources: L23, L30 (a stop hook looped after "stop").

**D2. A written human Stop must stop the script.** *Prevention open*: scripts read tagged rows but not a free-text "Stop:".
- Sources: L57.

**D3. Exact trigger phrases for heavy routines.**
- Sources: L8.

**D4. Design from what exists.** Brief a design from current renders, not from the spec's list, and draw only the new thing.
- Sources: L25.

**D5. Show options, don't describe geometry.** 3+ lettered variants with sliders, restate the pick.
- Sources: L29.

**D6. Never resend a stale copy of a page the owner edits live.** Read, edit, publish in one step.
- Sources: L27.

**D7. Make long runs visible.** Progress, per-step times, a live log.
- Sources: L5.

## E. Environment and platform

**E1. Machine-local state doesn't travel with the repo.** Tool paths, caches, hooks path.
- Check: path finder (env var, repo copy, default); end-of-day refuses when the hooks path is wrong; refresh caches every step that adds names.
- Sources: L37, L38, L48, L60. *L37, L38 prevention open.*

**E2. On Windows a recursive delete follows a directory junction into its target.**
- Check: shell guard refuses recursive deletes of folders holding links and names the link-only removal.
- Sources: L45.

**E3. Env-var prefixes force wildcard permission rules; use CLI flags.**
- Sources: L36 (prevention open).

**E4. Non-interactive pushes hang on credential prompts.** Disable the prompt and wrap the push in a timeout.
- Sources: L24.

## F. Context loss

**F1. Commit work in progress at every stop.** Sources: L1.
**F2. Evidence named only by a repeatable label gets overwritten.** Add a suffix on collision; test it. Sources: L13.
**F3. Session length, not model tier, drives cost; a cheap routing session that escalates real work just adds a switch.** One job per session, handoff, context guard. Sources: L55.

## G. Generated pages and artefacts

**G1. Generated UIs need unique, safe IDs.** Repeated element IDs bind controls to the wrong option; a store that rejects some characters loses data silently.
- Check: page builder refuses duplicate IDs; slugified IDs.
- Sources: L7, L20.

**G2. Sequence numbers by time, not by log order.** Sessions span midnight.
- Check: builder warns on an ID lower than an earlier-dated one.
- Sources: L6.

## H. Process and structure

**H1. One working folder.** Half-done red state hid in a separate worktree started late in a window. Sources: L2.
**H2. Every change item needs a named owner line, or nothing builds it.** *Prevention open* (lint FAIL proposed). Sources: L66.
**H3. Define "done" so set-aside and carried items can close.** *Prevention open*. Sources: L63.

## I. Our own tooling bugs

**I1. A partial copy of the workspace breaks anything that reads outside it.** Sources: L35 (no test of the copy).
**I2. Empty plans crash pools; handle "nothing to do" explicitly.** Sources: L56.

## Cross-theme patterns

- **Each fix exposed the next layer** in test selection (L39 → L40 → L41 → L42 → L53 → L67) and evidence matching (L34 → L51 → L62 → L63). Expect a mechanism to need 4-6 fixes; budget for it.
- **Closed means a named check with its own test.** Every record still open lacks one (P21).
- **Who noticed:** the `noticed` field (owner, check, main session) was not tallied here; see 06-gaps.

## Appendix: game-only

- L26: a bare text node in a design canvas can't be selected (make each text its own element).
- L28: a canvas preview ignored sliders bound inside attribute strings (cause unconfirmed).
