# 0.3.3 item 17: web frame-rate profile (C17)

**Date:** 2026-12-03. **Build:** web export 0.3.4 (`python -I _tools/build.py 0.3.4 --targets web --no-zip --smoke`, Rex; includes every 0.3.3 change plus 0.3.4 audio). **How:** `_meta/drafts/0.3.4/fps_probe.py` serves `game/builds/web` with itch's COOP/COEP headers and drives the installed Edge (headed, real GPU) through Playwright at 720 × 1280, device scale 1; FPS = `requestAnimationFrame` callbacks per second (Godot's web loop runs on rAF), with the 95th-percentile and worst frame times. Shots in `_meta/drafts/0.3.4/fps/`. Machine: RTX 3070 (ANGLE D3D11), 144 Hz display, so 144 is the ceiling. A 4× CPU throttle (CDP `Emulation.setCPUThrottlingRate`) stands in for a weaker laptop or phone.

## FPS per view

| View | Full speed: FPS (p95 ms) | 4× CPU throttle: FPS (p95 ms) |
|---|---|---|
| Welcome / farm view | 143.7 (7.0) | 56.4 (27.8) |
| First zoom, idle | 143.9 (7.0) | 61.8 (20.9) |
| First zoom, swiping the comb | 125.9 avg; one 0.9-1.1 s freeze | 48.5 avg; one 1.0 s freeze |
| Second zoom, open | 141.9 (7.1) | not run |
| Second zoom, cranking | 135.9 avg; one 0.9 s freeze | not run |
| Open Shop | 142.5 (7.0) | **41.7 (34.7)** |
| Victory overlay | 143.9 (7.0) | not run |

## What costs the frames

1. **Two first-use freezes of about 1 s each** (every run, any CPU speed): the first swipe that scrapes a cell (882-1063 ms, seen in 4 of 4 runs, then never again in that session) and the first crank of the barrel (924 ms). Playing `uncap_pop` and `bucket_land` from the Dev ▶ first did not move the swipe freeze, so it is not the sound starting; the likely cause is the Compatibility renderer compiling a material's shader the first time it draws (the scraped-cell / flying-cell materials; the spinning barrel, honey or crank-loop start for the second one). This is the likeliest "the fps is lower on itch.io" the designer felt: a hitch, not a low average.
2. **CPU-bound, not GPU-bound.** At full speed every view sits at the 144 Hz ceiling (p95 7 ms); with the CPU slowed 4× everything drops under 60 while the GPU is unchanged. Shadows are already off (no `shadow_enabled` in any scene), the bees are one `MultiMeshInstance3D`, and the project has no `SubViewport`, so none of the spec's examples is the cost.
3. **The open Shop is the heaviest view on a slow CPU** (41.7 FPS throttled vs 56-62 elsewhere): many Control rows with preview tiles, laid out and checked each frame (`shop_ui.gd:97` `_process`, `quick_buy_ui.gd:30` `_process` re-syncing visibility, `farm_ui.gd:432` re-placing labels every frame).

## Compression on itch (checked 2026-12-03, `curl -I` with `Accept-Encoding: gzip, deflate, br` on `html.itch.zone/html/20856231/`, the live 0.3.2 upload)

| File | Raw size (0.3.4) | Served | Content-Encoding | Load time (this connection) |
|---|---|---|---|---|
| `index.wasm` | 35,649,444 B | 8,361,486 B | gzip | 1.83 s |
| `index.pck` | 4,194,512 B (0.3.2 on itch: smaller, before the 44 SFX) | 175,420 B (0.3.2) | gzip | 0.53 s |
| `index.html` | 3,587 B | 1,879 B | gzip | 0.55 s |

itch serves all three gzipped with the COOP/COEP headers, so no change is needed for compression.

## Fix round (proposed, none changes the look)

- **Warm up the shaders behind the loading screen:** draw each material once (scraped cell, flying cell, pile and bucket cells, honey level, barrel at speed, jar fill) for one frame while the "Waking the bees…" screen still covers the game, so the first swipe and the first crank don't freeze. Before/after: the probe's `long50` count on the first swipe and first crank (now 1 each, about 0.9-1 s).
- **Cut per-frame UI work:** move the Shop, quick-buy and farm-label `_process` updates to signals (on open, buy, money change, view change), measured with the 4× throttle on the open Shop (now 41.7 FPS).

## Fix round results (2026-12-03, commit 0166183)

Same probe, same machine, web build 0.3.4 rebuilt (Rex). Tests: the 71 touched unit tests green (`_runs/20261203-183535`).

| Measure | Before | After |
|---|---|---|
| First scraping swipe (full speed) | one 882-1063 ms freeze (4 of 4 runs) | `long50` 0, worst frame 7.1 ms (cells scraped: `fps/c17_swipe.png`) |
| Farm view, 4× throttle | 56.4 FPS (p95 27.8) | 82.1 FPS (p95 20.8) |
| Open Shop, 4× throttle | 41.7 FPS (p95 34.7) | 80.7 FPS (p95 20.8) (`fps/c17_shop.png`) |
| Dev ▶ button | empty box on web | reads "Play" |

Not measured: the first crank (needs a full harvest in the probe); check it at play-test. The warm-up keeps the web loader up until `shader_warmup.gd` reports, at most 5 s.

## T17.1 check (2026-12-04)

| Clause | Verdict | Evidence |
|---|---|---|
| FPS per view on web (farm, both zooms, open Shop) | PASS | table at lines 7-15 |
| Before and after each fix | PASS for the swipe freeze, farm and Shop (lines 42-46). Gap: the first crank (second zoom) after-number was not measured (line 49) | lines 42-49 |
| Load time | PASS (per-file download time on itch, 0.53-1.83 s; no whole-page time-to-playable number was measured) | lines 25-29 |
| itch serves wasm and pck compressed | PASS (gzip on all three files) | lines 23-31 |
| Exported `index.html` comes from `game/web/shell.html`, no Godot default markup | Source side PASS: `export_presets.cfg:63` sets `custom_html_shell`, and `t_web_shell_is_branded_loader_with_progress` / `t_web_preset_uses_custom_shell` (`tests/test_web_shell.gd:22-41`). Exported side: the new check in `_tools/build.py` `smoke()` (goal T17.1) reads `builds/web/index.html`; not yet run | `_tools/build.py:99-106` |
| Smoke shot shows the branded loading screen | PASS: `_runs/smoke-0.3.4.png` shows sky blue over green ground, brown "Chill Bee Game" title, gold hexagon, honey bar, "Waking the bees..." (none of Godot's default splash) | `game/reports/_runs/smoke-0.3.4.png` |

Open: the first-crank after-fix FPS and a time-to-playable figure were never measured; they need a new profile run, so they stay as stated.

## Also seen

- The Dev panel's ▶ play buttons draw as empty boxes on the web build (the font has no ▶ glyph).
- `>>` on the farm view jumps straight to the victory screen.

## For 0.3.5 (juice) (profile) values

The GPU has a lot of headroom, but the CPU has none on a slow device, and `CPUParticles3D` cost CPU. Item 11 (flower sway) is a vertex shader (GPU only), so the report does not call for dropping it. **Set (designer 2026-12-03):** the caps are halved (`juice_max_live_particles` 60, `uncap_burst_cap_per_sweep` 20, `spin_stream_rate_max` 10, `victory_confetti_count` 20) and item 11 is kept. **Fix round (designer 2026-12-03):** all three items: the shader warm-up, the per-frame UI cut and the ▶ glyph.
