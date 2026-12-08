"""First-automation timeline model (Terry). Run: python -I fa_sim.py [motor_cost] [autosell_cost]"""
import sys

# --- config (game/scripts/default_config.tres + GDD Tree A/B) ---
BASE_S_PER_JAR = 6.0; FRAMES = 5; FRAME_JARS = 2; PRICE0 = 3.0
TAPS_PER_JAR = 4; BUCKET_FRAMES = 2; BOTTLE_S = 3.0; TRUCK_CAP = 10; TRIP0 = 30.0
# --- assumptions ---
ETA = 0.8            # attention factor (playtester away/slow), errs slow
TAP_RATE = 4.0       # relaxed taps/s (max_tap_rate = 5)
UNCAP_S_FRAME = 3.0  # manual uncap seconds per frame at Heated 0
LONG_FORK_S_FRAME = 1.0
OVERHEAD_S = 6.0     # zoom, lids, frame rise per hive
REACT_S = 5.0        # delay before the player notices a full hive
MOTOR_S_BUCKET = 4.0
SCRAPER_S_FRAME = 3.0

A = sys.argv[1:]
P = dict(
    motor_cost=float(A[0]) if len(A) > 0 else 150,
    autosell_cost=float(A[1]) if len(A) > 1 else 250,
    longfork_cost=float(A[2]) if len(A) > 2 else 200,
    scraper_cost=float(A[3]) if len(A) > 3 else 400,
    fd_base=60, fd_growth=1.30, fd_cut=0.15, fd_max=4,
    heat_post=0.04, gear_post=0.10,
)
LINES = {  # base, growth, max
    'swarm': (25, 1.18, 10), 'flight': (15, 1.15, 10), 'brand': (60, 1.25, 10),
    'heated': (40, 1.22, 5), 'gearing': (35, 1.20, 5), 'fd': (P['fd_base'], P['fd_growth'], P['fd_max']),
}
ONCE = {'motor': P['motor_cost'], 'autosell': P['autosell_cost'],
        'longfork': P['longfork_cost'], 'scraper': P['scraper_cost']}
GATES = {'motor': ('gearing', 2), 'autosell': ('fd', 1), 'longfork': ('heated', 3), 'scraper': ('longfork', 1)}

def cost(name, lv):
    if name in ONCE: return ONCE[name]
    b, g, _ = LINES[name]; return b * g ** lv

def rate(L):
    fill = (1 + .15 * L['swarm']) * (1 + .10 * L['flight']) / BASE_S_PER_JAR
    price = PRICE0 + 2.5 * L['brand']
    gear = L['gearing']
    if L['motor']:
        spin = MOTOR_S_BUCKET * (1 - P['gear_post'] * gear)
    else:
        spin = BUCKET_FRAMES * FRAME_JARS * TAPS_PER_JAR / TAP_RATE * (1 - .15 * gear)
    bucket_jars = BUCKET_FRAMES * FRAME_JARS
    chain = bucket_jars / (spin + bucket_jars * BOTTLE_S)          # centrifuge serial: spin then bottle
    trip = TRIP0 * (1 - P['fd_cut'] * L['fd'])
    truck = TRUCK_CAP / trip
    if L['scraper']:
        uncap_active = 0
        yieldm = 1 + P['heat_post'] * L['heated']
        chain = min(chain, BUCKET_FRAMES * FRAME_JARS / (BUCKET_FRAMES * SCRAPER_S_FRAME))
    else:
        per = LONG_FORK_S_FRAME if L['longfork'] else UNCAP_S_FRAME / (1 + .12 * L['heated'])
        uncap_active = FRAMES * per
        yieldm = 1 + 0.01 * L['heated']      # manual clean-cut bonus, up to +5%
    spin_active = 0 if L['motor'] else 2.5 * spin
    sell_active = 0 if L['autosell'] else 2.0
    active = uncap_active + spin_active + sell_active + (OVERHEAD_S if not L['scraper'] else 0)
    player = FRAMES * FRAME_JARS / (active + REACT_S) if active > 0 else 1e9
    jars = min(fill * yieldm, chain, truck, player)
    eta = 1.0 if (L['scraper'] and L['motor'] and L['autosell']) else ETA
    return price * jars * eta, dict(fill=fill * yieldm, chain=chain, truck=truck, player=player, jars=jars, active=active)

PLAN = ['swarm', 'brand', 'swarm', 'flight', 'gearing', 'swarm', 'gearing', 'motor',
        'brand', 'fd', 'autosell', 'swarm', 'heated', 'heated', 'heated', 'longfork',
        'swarm', 'brand', 'scraper']

def run(verbose=True):
    L = {k: 0 for k in list(LINES) + list(ONCE)}
    t = 0.0; money = 0.0; out = []
    for item in PLAN:
        if item in GATES:
            g, need = GATES[item]
            assert L[g] >= need, (item, g, L[g])
        c = cost(item, L[item])
        r, d = rate(L)
        dt = max(0.0, (c - money) / r)
        t += dt; money += r * dt - c; L[item] += 1
        out.append((item, L[item], c, t / 60, r * 60, d))
        if verbose:
            print(f"{t/60:6.2f} min  buy {item:9s} L{L[item]}  cost {c:7.1f}  income before {r*60:6.1f}/min  "
                  f"jars/s {d['jars']:.3f} [fill {d['fill']:.3f} chain {d['chain']:.3f} truck {d['truck']:.3f} player {d['player']:.3f}] active {d['active']:.1f}s")
    r, d = rate(L)
    if verbose:
        print(f"end income {r*60:.1f}/min, jars/s {d['jars']:.3f} (fill {d['fill']:.3f}, chain {d['chain']:.3f}, truck {d['truck']:.3f})")
    return out

if __name__ == '__main__':
    run()
