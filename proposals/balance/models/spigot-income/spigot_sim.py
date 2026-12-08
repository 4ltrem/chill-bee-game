"""Terry: Spigot Flow + income-side sim (throwaway). Bottleneck model A10 (first-automation-values.md), shipped 0.3 rows.
Serial centrifuge confirmed in centrifuge.gd (EMPTY->...->BOTTLING->EMPTY). Truck cap included (course-ending omitted it)."""
import math, sys

ETA = 0.8
TAPS_PER_S = 4.0

def mk(spig_cut=0.08, spig_max=5, spig_base=30.0, spig_g=1.20, price=3.0, spj=6.0, bottle=3.0,
       patch_base=40.0, patch_g=1.25):
    return dict(cut=spig_cut, pmax=spig_max, pb=spig_base, pg=spig_g, price=price, spj=spj,
                bottle=bottle, patch_base=patch_base, patch_g=patch_g)

ROWS = {  # base, growth, max
    'S': (25.0, 1.18, 10), 'F': (15.0, 1.15, 10), 'G': (35.0, 1.20, 5),
    'D': (60.0, 1.30, 4), 'A': (250.0, 1.0, 1),
}

def cost(cfg, row, lv):
    if row == 'P':
        return math.floor(cfg['pb'] * cfg['pg'] ** lv)
    if row == 'H':
        return math.floor(cfg['patch_base'] * cfg['patch_g'] ** lv)
    b, g, _ = ROWS[row]
    return math.floor(b * g ** lv)

def rowmax(cfg, row):
    if row == 'P': return cfg['pmax']
    if row == 'H': return 6
    return ROWS[row][2]

def stages(cfg, L):
    fill = (1 + 0.15 * L['S']) * (1 + 0.1 * L['F']) / cfg['spj']
    turns = math.ceil(16 * (1 - 0.15 * L['G']) - 1e-9)
    crank = turns / TAPS_PER_S
    bott = 4 * cfg['bottle'] * max(1 - cfg['cut'] * L['P'], 0)
    chain = 4 / (crank + bott)
    truck = 10 / (30 * (1 - 0.15 * L['D']))
    return fill, chain, truck

def rate(cfg, L):  # $/s
    return cfg['price'] * ETA * min(stages(cfg, L))

def binding(cfg, L):
    f, c, t = stages(cfg, L)
    m = min(f, c, t)
    return 'fill' if m == f else ('chain' if m == c else 'truck')

def run(cfg, order, horizon=60 * 120, verbose=False):
    L = dict(S=0, F=0, G=0, P=0, D=0, A=0, H=0)
    t, money, log, i = 0.0, 0.0, [], 0
    while i < len(order) and t < horizon:
        row = order[i]
        if L[row] >= rowmax(cfg, row):
            i += 1; continue
        c = cost(cfg, row, L[row])
        r = rate(cfg, L)
        need = c - money
        if need > 0:
            t += need / r; money = c
        money -= c
        log.append((row, L[row] + 1, c, t / 60, r * 60, binding(cfg, L)))
        L[row] += 1
        i += 1
    if verbose:
        for e in log:
            print('  %s%d $%-4d at %5.2f min  ($%.1f/min before, %s)' % e)
    a = next((e[3] for e in log if e[0] == 'A'), None)
    h6 = next((e[3] for e in log if e[0] == 'H' and e[1] == 6), None)
    return a, h6, L, log

ORDER_A = list('FSFSPGSPDA') + list('HHHHHH')
ORDER_B = list('FSFSPGSPDA') + list('HSHPHSHPHGHD')  # mixed after Auto-Sell
ORDER_E = list('FFSSSP') + list('HHHHHH')
ORDER_D = list('HHHHHH')

def greedy(cfg, minutes=60, verbose=False):
    """Best-payback buyer over Tree A/B rows (no patches). Reports where it stops (dead levels)."""
    L = dict(S=0, F=0, G=0, P=0, D=0, A=0, H=0)
    t, money, log = 0.0, 0.0, []
    while t < minutes * 60:
        r = rate(cfg, L); best = None
        for row in 'SFGPD':
            if L[row] >= rowmax(cfg, row): continue
            c = cost(cfg, row, L[row])
            L2 = dict(L); L2[row] += 1
            gain = rate(cfg, L2) - r
            if gain <= 1e-12: continue
            pb = c / gain
            if best is None or pb < best[0]: best = (pb, row, c)
        if best is None: break
        _, row, c = best
        need = c - money
        if need > 0: t += need / r; money = c
        if t > minutes * 60: break
        money -= c; L[row] += 1
        log.append((row, L[row], c, t / 60, binding(cfg, L)))
    if verbose:
        print('  ' + ' '.join('%s%d@%.1f' % (e[0], e[1], e[3]) for e in log))
    return L, rate(cfg, L) * 60, log

VARIANTS = {
    'live 0.08x5 $30x1.20': mk(),
    'spec 0.12x5 $30x1.20': mk(spig_cut=0.12),
    'prop 0.07x10 $30x1.18': mk(spig_cut=0.07, spig_max=10, spig_g=1.18),
    'alt 0.08x8 $30x1.20': mk(spig_cut=0.08, spig_max=8),
}

if __name__ == '__main__':
    for name, cfg in VARIANTS.items():
        print('==', name)
        for pn, o in (('A', ORDER_A), ('B', ORDER_B), ('E', ORDER_E), ('D', ORDER_D)):
            a, h6, L, log = run(cfg, o, verbose=('-v' in sys.argv and pn == 'A'))
            print('  %s: Auto-Sell %s  victory %s' % (pn, 'never' if a is None else '%.1f' % a, '%.1f' % h6 if h6 else '-'))
        Lg, inc, log = greedy(cfg, 60, verbose='-g' in sys.argv)
        f, c, tr = stages(cfg, Lg)
        print('  greedy 60 min: %s  $%.1f/min  fill %.3f chain %.3f truck %.3f' % (
            {k: v for k, v in Lg.items() if k in 'SFGPD'}, inc, f, c, tr))
        pmax = cfg['pmax']
        tot = sum(cost(cfg, 'P', l) for l in range(pmax))
        print('  spigot costs:', [cost(cfg, 'P', l) for l in range(pmax)], 'total', tot,
              ' bottling s/jar:', [round(cfg['bottle'] * (1 - cfg['cut'] * l), 2) for l in range(pmax + 1)])
        Lmax = dict(S=10, F=10, G=5, P=pmax, D=4)
        print('  caps at all-max: fill %.3f chain %.3f truck %.3f' % stages(cfg, Lmax))
