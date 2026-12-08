---
author: terry
type: balance
status: proposed
description: Numbers for the multi-jar Spigot Flow - recommends A-fit with carry (1/1/1/2/3 jars, batch 3.0/2.58/2.16/1.74/2.7/2.7 s), costs unchanged, no dead level
---
# Spigot Flow multi-jar: balance numbers
**Sources:** `GDD.md` (Spigot Flow, Faster Delivery, bottling), [proposals/design/spigot-multi-jar.md](../design/spigot-multi-jar.md), [proposals/balance/upgrade-max-levels.md](upgrade-max-levels.md), `game/scripts/centrifuge.gd:436-457`, `game/scripts/game_config.gd:35,43,104-108`, `game/reports/_runs/terry-max-levels/levels_sim.py`.
**Trigger:** the designer, 12/8: "the goal with the spigot upgrade is to fill more jars at once"; Gerard's proposal names the parameters.

---

## Model

This uses the bottleneck model from `upgrade-max-levels.md`.

- **Chain:** at Gearing 5 the chain is 4 / (1.0 s crank + k × b), where b is the batch time and k is the number of batches per 4-jar bucket.
- **Fill:** tops out at 0.833 jars/s.
- **Truck:** tops out at 10/12 = 0.833 jars/s at Delivery 5. Delivery is now five −12% steps, so the ladder is 0.379 / 0.439 / 0.521 / 0.641 / 0.833.
- **Batches per bucket:** with pour-now, k = ceil(4/n). With carry, k = 4/n: leftover honey waits in the bucket for the next pour, as the existing leftover rule already does.

## Key finding: the 4-jar bucket decides it

- **Option A as written** (hold 1.74 s at levels 4-5): level 4 already reaches 0.893 jars/s, which is past 0.833, so level 5 is dead.
- **Option B** (keep −14% at every level): level 4 reaches 1.10 and level 5 reaches 1.43, so level 5 is dead.
- **The condition:** for level 5 to be worth buying, the level-4 batch must take more than 1.9 s (1 + 2b > 4.8).

## Recommended: A-fit with carry

| Level | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Jars at once | 1 | 1 | 1 | 1 | 2 | 3 |
| Batch time (s) | 3.0 | 2.58 | 2.16 | 1.74 | **2.7** | **2.7** |
| Time factor | 1 | 0.86 | 0.72 | 0.58 | 0.90 | 0.90 |
| Effective s/jar | 3.0 | 2.58 | 2.16 | 1.74 | 1.35 | 0.90 |
| Chain (jars/s) | 0.308 | 0.353 | 0.415 | 0.503 | 0.625 | 0.870 |

- **Throughput is today's ladder.** In throughput, A-fit equals option C; the difference is that the gain at levels 4-5 comes from the extra jars, not from speed.
- **Costs are unchanged:** $30 × 1.30 (30 / 39 / 50 / 65 / 85, $269 in all).
- **No dead level**, so the max-level rule holds.
- **Fallback, pour-now:** b4 = 2.64 s, b5 = 1.8 s. Level 5's third nozzle then fills a lone jar every other batch, so all of level 5's gain comes from the time cut.

## Checks

- **Ceilings:** fill 0.833, chain 0.870 and truck 0.833 jars/s meet. The post-victory cap stays $120/min.
- **Pacing:** player A buys only Spigot levels 1-2, which are unchanged. Auto-Sell stays at 14.0 min and victory at 24.8 min (target 25). Player B stays at 28.6 min and player E at 16.0 min.
- **Not simulated:** these timings are hand-worked; `levels_sim.py` was not re-run. The best-payback buyer's max-out time moves about +1.4 min because of the extra $171 Delivery level.
- **Caps:** 10 empties shown is enough (at least 3 are needed). The ground-jar cap and each crate tier must hold at least 4 (one bucket).
- **Carry:** the bucket holds up to 2 extra jars on top of 4 (honey level up to 150%). Bob checks that this looks right.
- **Stagger:** 0.12 s between jars. Three jars span 0.24 s, well inside 2.7 s.
- **Unchanged:** the rush gap (1.215 / 1.173 / 1.121 / 1.004 at 0 / 20 / 50 / 150 Crystals), κ and the target run length.

## Questions for the designer

1. **Slower pours at levels 4-5:** each pour there is visibly slower than at level 3 (2.7 s against 1.74 s) but fills 2 or 3 jars. Is that acceptable? Any shorter level-4 batch makes level 5 dead.
2. **Short batches:** carry (recommended; this reverses Gerard's pour-now), or pour-now with b5 = 1.8 s?
3. **Ceiling:** just meet it (recommended)? Headroom beyond it is wasted until crate tiers bring bigger truck loads in 0.4.
4. **Minimums:** confirm a ground-jar cap of at least 4 and at least 3 empties per crate tier.
5. **Stagger:** confirm 0.12 s.
