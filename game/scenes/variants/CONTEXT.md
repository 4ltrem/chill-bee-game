# game/scenes/variants - colorbox prop variants (Milo, the Modeler)

One job: a few colorbox takes on each model (prop) requested, for the designer to pick from on a compare page. Each variant is a primitive-only `.tscn` in the approved palette. The picked variant is promoted by Bob into `game/scenes/props/`; the rest stay here as history.

## Inputs
- Working (this run): the request, which names the prop, its footprint in cells (cell size 2.0), and the variant count (default 3)
- Reference (every run): one existing prop scene from `../props/` named in the request
- Reference (every run): `../../../STYLE_GUIDE.md` (V1 to V6, palette tokens), and the material files in `../../materials/`

Do NOT load: `GDD.md` unless the request names a prop the style guide cannot place, `reports/`, `_meta/agent-runs.md`, and the review folders.

## Process
1. Check the request names a prop, a footprint and a variant count. If one is missing, stop and ask.
2. Read the style reference scene and the palette materials you need.
3. Write each variant as `<prop>-r<N>/<prop>-r<N>-a.tscn`, `-b`, `-c` (N = the vote round; a new folder every round, never an earlier round's, so each voted round survives until it is committed; `model_shots.py` refuses a folder without `-r<N>`): a root `Node3D` with primitive `MeshInstance3D` parts (Box, Cylinder, Sphere, Prism), palette materials only, origin at the footprint centre on the ground (y = 0).
4. Make the variants different takes on the same prop, with the same footprint. Group each feature under one named node and put any tilt on one `Pose` parent (the parts convention in `.claude/agents/modeler.md`).
   - A later round that only recombines parts the designer has already seen (add B's part to A, drop a part, swap a material, nudge a part) is not a Milo run: the orchestrator writes it with `_tools/compose_variant.py OUT --base A.tscn --graft B.tscn:NODE --drop NODE --material NODE=NAME --move NODE=DX,DY,DZ`. Milo is for new shapes.
5. Hand back the list of files and any palette token that had no material file.

## Outputs
- `game/scenes/variants/<prop>-r<N>/<prop>-r<N>-a.tscn`, `-b.tscn`, `-c.tscn` (only these; the older unnumbered folders, e.g. `hive-frames/` = round 9, stay as they are)

## Check
- Shots and judgement are not this shelf's job. `_tools/model_shots.py <prop>-r<N>` loads all the variants once, side by side on one shared test grid, shoots each close up (the farm camera angle by default; `--iso`, `--cam-pitch`/`--cam-yaw` change the camera and `--rot`/`--offset` turn or move every variant, so a model stays level on the ground and the shot sets the view), and runs `_tools/style_check.py`; `_tools/compare_page.py` builds the vote page (yes / maybe / no).
- The designer's pick on the compare page ends the run. Bob then promotes the picked variant into `game/scenes/props/`.
