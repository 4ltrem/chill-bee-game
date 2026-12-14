#!/bin/bash
# Spigot look round 2: one close-up per level of variants a/b/c, all at the same scale (camera fitted to Level5),
# each level moved onto Level5's spot (x = 6) so it sits in frame. Rex runs this (model shots run in Rex's shell).
set -e
cd "$(dirname "$0")/../../.."
R=${1:-2}  # round number: bash _meta/drafts/0.3.7/spigot-r2-snaps.sh 3
O=game/reports/variants/spigot-levels/round-$R/levels
BG=0.96,0.95,0.91
for x in a b c; do
  for n in 1 2 3 4 5; do
    hide=""
    for k in 1 2 3 4 5; do [ "$k" != "$n" ] && hide="$hide,Level$k"; done
    hide=${hide#,}
    if [ "$n" = 5 ]; then
      python -I _tools/model_snap.py scenes/variants/spigot-levels-r$R/spigot-levels-r$R-$x.tscn \
        --out $O/r$R-$x-L$n.png --px 480 --fit Level5 --hide "$hide" --bg $BG
    else
      python -I _tools/model_snap.py scenes/variants/spigot-levels-r$R/spigot-levels-r$R-$x.tscn \
        --out $O/r$R-$x-L$n.png --px 480 --fit Level5 --hide "$hide" --bg $BG \
        --call "Level$n:set_indexed=[\"position:x\", 6.0]"
    fi
  done
done
