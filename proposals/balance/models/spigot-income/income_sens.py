"""Terry: income-side sensitivity (throwaway). Varies base price and seconds per jar under the proposed Spigot row."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spigot_sim import mk, run, greedy, stages, ORDER_A, ORDER_E

print('price spj | A Auto-Sell | A victory | E victory | margin E-AutoSell | greedy $/min@60 | base chain/fill headroom')
for price, spj in ((3, 6), (2, 6), (4, 6), (3, 5), (3, 8), (5, 10), (3, 4)):
    cfg = mk(spig_cut=0.07, spig_max=10, spig_g=1.18, price=price, spj=spj)
    a, h, *_ = run(cfg, ORDER_A)
    _, e, *_ = run(cfg, ORDER_E)
    Lg, inc, _ = greedy(cfg, 60)
    L0 = dict(S=0, F=0, G=0, P=0, D=0, A=0, H=0)
    f, c, t = stages(cfg, L0)
    print('$%d %2ds | %5.1f | %5.1f | %5.1f | %+5.1f | %6.1f | %.2f' % (price, spj, a, h, e, e - a, inc, c / f))
