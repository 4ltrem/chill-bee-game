"""Terry: Spigot Flow multi-jar (option A), final model (throwaway; supersedes multijar_sim.py and
multijar_levers.py in this folder, whose slot-wait rule was too narrow).
Bottleneck model of terry-max-levels/levels_sim.py (A10 + truck), with:
  * bottling in pour rounds: a batch of B whole jars takes ceil(B / k) rounds, k = min(K[level], S, B);
    each round = POUR (the fly-in is inside it, as centrifuge.gd:438 does per jar today);
  * slot wait: round i+1 waits FLY more when j_i + j_(i+1) > S (its empties are still out; a slot gets an
    empty again only when its full jar lands on the truck, 0.3.7 item 3);
  * the crate as a finite buffer (decided 12/8: no empty jar in a slot = bottling pauses). While the truck is
    away at most S jars are bottled, so the truck/crate system rate is C / (T + max(C - min(S, c T), 0) / c).
Run: python -I multijar_model.py [table]"""
import math, sys

ETA, TAPS, SPJ = 0.8, 4.0, 6.0
POUR, FLY = 3.0, 0.5
ROWS = dict(S=(25, 1.18, 10), F=(15, 1.15, 10), G=(35, 1.20, 5), D=(60, 1.30, 4), A=(250, 1.0, 1), H=(40, 1.25, 6))
CURVE = (1, 2, 3, 4, 5, 6)


def mk(curve=CURVE, pb=30, pg=1.30, slots=2, batch=4, pause=True, dmax=4, trip=30.0, cap=10, price=3.0, old_cut=None):
    return dict(curve=curve, pb=pb, pg=pg, slots=slots, batch=batch, pause=pause, dmax=dmax, trip=trip, cap=cap,
                price=price, old_cut=old_cut)


def cost(V, r, lv):
    b, g = (V['pb'], V['pg']) if r == 'P' else ROWS[r][:2]
    return math.floor(b * g ** lv)


def rmax(V, r):
    return len(V['curve']) - 1 if r == 'P' else (V['dmax'] if r == 'D' else ROWS[r][2])


def bottling_seconds(K, S, B):
    k = min(K, S, B)
    rounds, left = [], B
    while left > 0:
        j = min(k, left); rounds.append(j); left -= j
    waits = sum(1 for a, b in zip(rounds, rounds[1:]) if a + b > S)
    return len(rounds), len(rounds) * POUR + waits * FLY


def chain(V, L, G=None):
    g = L['G'] if G is None else G
    crank = math.ceil(16 * (1 - 0.15 * g) - 1e-9) / TAPS
    B = V['batch']
    if V['old_cut'] is not None:
        return B / (crank + B * POUR * (1 - V['old_cut'] * L['P']))
    return B / (crank + bottling_seconds(V['curve'][L['P']], V['slots'], B)[1])


def stages(V, L):
    fill = (1 + 0.15 * L['S']) * (1 + 0.1 * L['F']) / SPJ
    c = chain(V, L)
    T = V['trip'] * (1 - 0.15 * L['D'])
    C = V['cap']
    sysr = C / (T + max(C - min(V['slots'], c * T), 0) / c) if V['pause'] else min(c, C / T)
    return fill, c, C / T, sysr


def rate(V, L):
    f, c, t, s = stages(V, L)
    return V['price'] * ETA * min(f, s)


def run(V, order):
    L = dict.fromkeys('SFGPDAH', 0)
    t = money = 0.0
    a = h6 = None
    for r in order:
        if L[r] >= rmax(V, r):
            continue
        c = cost(V, r, L[r])
        if c > money:
            t += (c - money) / rate(V, L); money = c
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
            if L[r] >= rmax(V, r): continue
            L2 = dict(L); L2[r] += 1
            gain = rate(V, L2) - r0
            if gain <= 1e-12: continue
            c = cost(V, r, L[r])
            if best is None or c / gain < best[0]: best = (c / gain, r, c)
        if best is None: break
        _, r, c = best
        if c > money: t += (c - money) / r0; money = c
        if t > minutes * 60: break
        money -= c; L[r] += 1
    dead = {r: rmax(V, r) - L[r] for r in 'SFGPD' if rmax(V, r) - L[r] > 0}
    return t / 60, rate(V, L) * 60, dead


ORDERS = dict(A=list('FSFSPGSPDA') + list('HHHHHH'), A1=list('FSFSPGSDA') + list('HHHHHH'),
              B=list('FSFSPGSPDA') + list('HSHPHSHPHGHD'),
              E=list('FFSSSP') + list('HHHHHH'), D=list('HHHHHH'))

VARIANTS = [
    ('R0 live 0.3.6 row (-14% x5), unbounded +N crate', mk(old_cut=0.14, pause=False, slots=99)),
    ('R1 live row, t1 crate + pause', mk(old_cut=0.14, slots=2)),
    ('M0 multi-jar 1..6, t1 crate, unbounded +N', mk(pause=False)),
    ('M1 multi-jar 1..6, t1 crate + pause (decided)', mk()),
    ('M2 = M1, t2 crate (4 slots)', mk(slots=4)),
    ('M3 = M1, t3 crate (6 slots)', mk(slots=6)),
    ('M4 = M1, t3 crate, Deep Frame 3 (B 10)', mk(slots=6, batch=10)),
    ('L1 = M1, truck trip 20 s', mk(trip=20.0)),
    ('L2 = M1, truck trip 15 s', mk(trip=15.0)),
    ('L3 = M1, price $4', mk(price=4.0)),
    ('L4 = M1, start crate t2', mk(slots=4)),
    ('L5 = M1, trip 15 s, t3 crate', mk(trip=15.0, slots=6)),
    ('P1 = M1, Spigot $20 x 1.30', mk(pb=20)),
    ('P2 = M1, Spigot $45 x 1.30', mk(pb=45)),
]

if __name__ == '__main__':
    for name, V in VARIANTS:
        out = []
        for dm in (4, 5):
            V2 = dict(V); V2['dmax'] = dm
            f, c, t, s = stages(V2, dict(S=10, F=10, G=5, P=rmax(V2, 'P'), D=dm))
            out.append('D%d fill %.3f chain %.3f truck %.3f sys %.3f = $%.1f/min (%d jars/h)' % (
                dm, f, c, t, s, V['price'] * ETA * min(f, s) * 60, round(min(f, s) * 3600)))
        f0, c0, t0, s0 = stages(V, dict(S=0, F=0, G=0, P=0, D=0))
        res = {k: run(V, o) for k, o in ORDERS.items()}
        gt, ginc, dead = greedy(V)
        print('== %s' % name)
        print('   base fill %.3f chain %.3f sys %.3f | A AS %.1f win %.1f | A one-Spigot AS %.1f win %.1f | B %.1f | E %.1f | D %.1f' % (
            f0, c0, s0, res['A'][0], res['A'][1], res['A1'][0], res['A1'][1], res['B'][1], res['E'][1], res['D'][1]))
        print('   ' + ' ; '.join(out))
        print('   best-payback buyer: stops %.1f min at $%.1f/min, dead %s' % (gt, ginc, dead))
    print('Spigot $30 x 1.30 costs:', [cost(mk(), 'P', l) for l in range(5)], sum(cost(mk(), 'P', l) for l in range(5)))
    if 'table' in sys.argv:
        for curve in (CURVE, (1, 2, 4, 6)):
            print('curve', curve)
            for B in (4, 6, 8, 10):
                for S in (2, 4, 6):
                    bs = [bottling_seconds(k, S, B) for k in curve]
                    dead = [i for i in range(1, len(curve)) if bs[i][1] >= bs[i - 1][1] - 1e-9]
                    print('  B=%2d S=%d rounds %s bottling s %s dead levels %s' % (
                        B, S, [x[0] for x in bs], [x[1] for x in bs], dead))
        print('batches where every K=1..6 lowers the rounds:',
              [B for B in range(2, 41) if all(math.ceil(B / k) < math.ceil(B / (k - 1)) for k in range(2, 7))])
