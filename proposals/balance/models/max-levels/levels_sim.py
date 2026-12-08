"""Terry: upgrade max-level options (throwaway). Same bottleneck model as
proposals/balance/models/spigot-income/spigot_sim.py (A10 + truck), with every row's
step, max level and cost made a parameter so caps can be compared."""
import math

ETA, TAPS, PRICE, SPJ, BOTTLE = 0.8, 4.0, 3.0, 6.0, 3.0

# row: (base cost, growth, max level, step)
LIVE = dict(S=(25, 1.18, 10, 0.15), F=(15, 1.15, 10, 0.10), G=(35, 1.20, 5, 0.15),
            P=(30, 1.18, 10, 0.07), D=(60, 1.30, 4, 0.15), A=(250, 1.0, 1, 0), H=(40, 1.25, 6, 0))


def variant(**rows):
    v = dict(LIVE)
    v.update(rows)
    return v


def cost(V, r, lv):
    b, g, _, _ = V[r]
    return math.floor(b * g ** lv)


def stages(V, L):
    fill = (1 + V['S'][3] * L['S']) * (1 + V['F'][3] * L['F']) / SPJ
    crank = math.ceil(16 * (1 - V['G'][3] * L['G']) - 1e-9) / TAPS
    chain = 4 / (crank + 4 * BOTTLE * max(1 - V['P'][3] * L['P'], 0))
    truck = 10 / (30 * (1 - V['D'][3] * L['D']))
    return fill, chain, truck


def rate(V, L):
    return PRICE * ETA * min(stages(V, L))


def run(V, order):
    L = dict.fromkeys('SFGPDAH', 0)
    t = money = 0.0
    a = h6 = None
    for r in order:
        if L[r] >= V[r][2]:
            continue
        c = cost(V, r, L[r])
        need = c - money
        if need > 0:
            t += need / rate(V, L); money = c
        money -= c; L[r] += 1
        if r == 'A': a = t / 60
        if r == 'H' and L[r] == 6: h6 = t / 60
    return a, h6


def greedy(V, minutes=90):
    L = dict.fromkeys('SFGPDAH', 0)
    t = money = 0.0
    while True:
        r0 = rate(V, L); best = None
        for r in 'SFGPD':
            if L[r] >= V[r][2]: continue
            L2 = dict(L); L2[r] += 1
            gain = rate(V, L2) - r0
            if gain <= 1e-12: continue
            c = cost(V, r, L[r])
            if best is None or c / gain < best[0]: best = (c / gain, r, c)
        if best is None: break
        _, r, c = best
        need = c - money
        if need > 0: t += need / r0; money = c
        if t > minutes * 60: break
        money -= c; L[r] += 1
    dead = {r: V[r][2] - L[r] for r in 'SFGPD' if V[r][2] - L[r] > 0}
    return t / 60, rate(V, L) * 60, dead


ORDERS = dict(A=list('FSFSPGSPDA') + list('HHHHHH'), B=list('FSFSPGSPDA') + list('HSHPHSHPHGHD'),
              E=list('FFSSSP') + list('HHHHHH'))

V = {
    '0 live (S10 F10 G5 P10x7% D4)': LIVE,
    '1 Spigot 5 x 14%, $30 x 1.18': variant(P=(30, 1.18, 5, 0.14)),
    '1b Spigot 5 x 14%, $30 x 1.30': variant(P=(30, 1.30, 5, 0.14)),
    '1c Spigot 5 x 14%, $30 x 1.45': variant(P=(30, 1.45, 5, 0.14)),
    '2 common cap 5, steps kept': variant(S=(25, 1.18, 5, 0.15), F=(15, 1.15, 5, 0.10),
                                          P=(30, 1.18, 5, 0.07)),
    '2b common cap 5, Spigot 5 x 8% (pre-12/5)': variant(S=(25, 1.18, 5, 0.15), F=(15, 1.15, 5, 0.10),
                                                        P=(30, 1.20, 5, 0.08)),
    '3 common cap 5, steps doubled, costs x growth^2': variant(
        S=(25, 1.18 ** 2, 5, 0.30), F=(15, 1.15 ** 2, 5, 0.20), P=(30, 1.18 ** 2, 5, 0.14)),
    '4 common cap 10, G/D steps halved': variant(G=(35, 1.20 ** 0.5, 10, 0.075),
                                                 D=(60, 1.30 ** 0.5, 8, 0.075)),
}

if __name__ == '__main__':
    for name, v in V.items():
        Lmax = {r: v[r][2] for r in 'SFGPD'}
        f, c, tr = stages(v, Lmax)
        cap = PRICE * ETA * min(f, c, tr) * 60
        res = {k: run(v, o) for k, o in ORDERS.items()}
        gt, ginc, dead = greedy(v)
        ptot = sum(cost(v, 'P', l) for l in range(v['P'][2]))
        print('== %s' % name)
        print('   ceilings fill %.3f chain %.3f truck %.3f -> cap $%.1f/min ; spigot costs %s = $%d' % (
            f, c, tr, cap, [cost(v, 'P', l) for l in range(v['P'][2])], ptot))
        print('   A AS %.1f win %.1f | B AS %.1f win %.1f | E win %.1f' % (
            res['A'][0], res['A'][1], res['B'][0], res['B'][1], res['E'][1]))
        print('   best-payback buyer: all-useful-maxed at %.1f min, $%.1f/min, dead levels %s' % (gt, ginc, dead))
