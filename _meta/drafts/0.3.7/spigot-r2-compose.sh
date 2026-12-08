#!/bin/bash
# Spigot look round 2 (multi-jar Spigot Flow, option A, designer 12/8): levels 1-5 = 2..6 outlets,
# recombined from r1-b's Y (its Level4, 2 nozzles) and 3-fan (its Level5) with compose_variant.py.
#   Level1 = Y (2)   Level2 = fan (3)   Level3 = Y + Y (4)   Level4 = Y + fan (5)   Level5 = fan + fan (6)
# a/b/c differ only in s, half the gap between the two units' centres (0.45 / 0.55 / 0.65).
# Usage: bash _meta/drafts/0.3.7/spigot-r2-compose.sh [--dry-run]
set -e
cd "$(dirname "$0")/../../.."
SRC=game/scenes/variants/spigot-levels-r1/spigot-levels-r1-b.tscn
DRY=$1
for pair in a:0.45 b:0.55 c:0.65; do
  x=${pair%%:*}; s=${pair##*:}
  yl=$(awk "BEGIN{print -1.5-$s}"); yr=$(awk "BEGIN{print -1.5+$s}")
  fl=$(awk "BEGIN{print -3-$s}"); fr=$(awk "BEGIN{print -3+$s}")
  python -I _tools/compose_variant.py game/scenes/variants/spigot-levels-r2/spigot-levels-r2-$x.tscn --base $SRC $DRY \
    --drop "Level1/*" --drop "Level2/*" --drop "Level3/*" --drop "Level4/*" --drop "Level5/*" \
    --graft $SRC:Level4@Level1 --copy Level1/Level4=YA --drop Level1/Level4 --move Level1/YA=-1.5,0,0 \
    --graft $SRC:Level5@Level2 --copy Level2/Level5=FanA --drop Level2/Level5 --move Level2/FanA=-3,0,0 \
    --graft $SRC:Level4@Level3 --copy Level3/Level4=YA --copy Level3/Level4=YB --drop Level3/Level4 \
      --move Level3/YA=$yl,0,0 --move Level3/YB=$yr,0,0 \
    --graft $SRC:Level4@Level4 --graft $SRC:Level5@Level4 --copy Level4/Level4=YA --copy Level4/Level5=FanB \
      --drop Level4/Level4 --drop Level4/Level5 \
      --move Level4/YA=$yl,0,0 --move Level4/FanB=$fr,0,0 \
    --graft $SRC:Level5@Level5 --copy Level5/Level5=FanA --copy Level5/Level5=FanB --drop Level5/Level5 \
      --move Level5/FanA=$fl,0,0 --move Level5/FanB=$fr,0,0 \
    --move Level1=-3,0,0 --move Level2=-1.5,0,0 --move Level4=1.5,0,0 --move Level5=3,0,0
done
