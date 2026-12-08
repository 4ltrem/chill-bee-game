#!/bin/bash
# Spigot look round 2: one close-up per level of variants a/b/c, all at the same scale (camera fitted to Level5),
# each level moved onto Level5's spot (x = 6) so it sits in frame. Rex runs this (model shots run in Rex's shell).
set -e
cd "$(dirname "$0")/../../.."
O=game/reports/variants/spigot-levels/round-2/levels
for x in a b c; do
  for n in 1 2 3 4 5; do
    hide=""
    for k in 1 2 3 4 5; do [ "$k" != "$n" ] && hide="$hide,Level$k"; done
    hide=${hide#,}
    if [ "$n" = 5 ]; then
      python -I _tools/model_snap.py scenes/variants/spigot-levels-r2/spigot-levels-r2-$x.tscn \
        --out $O/r2-$x-L$n.png --px 480 --fit Level5 --hide "$hide"
    else
      python -I _tools/model_snap.py scenes/variants/spigot-levels-r2/spigot-levels-r2-$x.tscn \
        --out $O/r2-$x-L$n.png --px 480 --fit Level5 --hide "$hide" \
        --call "Level$n:set_indexed=[\"position:x\", 6.0]"
    fi
  done
done
