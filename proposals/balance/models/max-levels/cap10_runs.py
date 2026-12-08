"""Terry: common cap 10 with Delivery at 10 x 6% (levels_sim.py option 4 used 8 x 7.5%), and the Spigot
chain per level at Gearing 5 for the live and 5 x 14% rows. Supersedes cap10_check.py (crashed on E's
missing Auto-Sell)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels_sim as m

v = m.variant(G=(35, 1.20 ** 0.5, 10, 0.075), D=(60, 1.30 ** 0.5, 10, 0.06))
L = {r: v[r][2] for r in 'SFGPD'}
print('cap10 ceilings', [round(x, 3) for x in m.stages(v, L)])
print('cap10 runs', {k: m.run(v, o) for k, o in m.ORDERS.items()})
gt, inc, dead = m.greedy(v)
print('cap10 greedy maxed %.1f min $%.1f/min dead %s' % (gt, inc, dead))
for name, cut, n in (('live 10 x 7%', 0.07, 10), ('5 x 14%', 0.14, 5)):
    print(name, [round(4 / (1.0 + 12 * (1 - cut * l)), 3) for l in range(n + 1)])
