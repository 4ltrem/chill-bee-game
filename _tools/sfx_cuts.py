"""Measure sound effects and render the candidate cuts a vote note asks for (plan: _meta/drafts/0.3.4/plan-sfx-cuts.md).

    python -I _tools/sfx_cuts.py analyze FILE... --out DIR [--loop PATH]...
        -> DIR/analysis.json (per file: duration, rate used, peak, loudness, head/tail silence,
           10 ms RMS envelope, onsets, bursts, quiet gaps, and the seam for --loop files),
           DIR/<stem>.svg (waveform) and DIR/report.md (one row per file)
    python -I _tools/sfx_cuts.py render RECIPES.json --out DIR [--analysis DIR/analysis.json]
        -> DIR/<moment>/<Letter>_<desc>.ogg + <same stem>.svg, and DIR/<moment>/notes.json {file: line}

Recipe: {"<moment>": {"source": PATH, "loop": bool, "cuts": [{"letter": "A", "desc": "...",
  "start": S | "onset:N" (0-based, minus the 10 ms pad) | "after_head", "length": S,
  "slices": "onsets" (one cut per burst, lettered A..; "max_slices": N), "tempo": T (pitch kept),
  "rate": R (pitch moves with speed), "gain_db": G, "fade_in": S, "fade_out": S, "loop_times": N,
  "seam_preview": S (the last S s before the loop end, then the first S s; "loop_end": S, default the seam's suggested end)}]}}
Every recipe is resolved before ffmpeg runs, so one that names a missing onset renders nothing.

ffmpeg: the FFMPEG environment variable, then PATH; ffprobe: FFPROBE, then beside ffmpeg, then PATH.
Standard library only, so it runs with `python -I`. All outputs must be inside the repo (or the system temp folder, for the tests).
"""
import argparse
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
from array import array

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
FRAME_MS = 10
FLOOR_DB = -120.0
SILENCE_BELOW_PEAK = 45.0
SILENCE_MIN_DB = -60.0
ONSET_RISE_DB = 9.0
ONSET_LOOKBACK_MS = 50
ONSET_MIN_GAP_S = 0.060
BURST_DROP_DB = 20.0
PAD_BEFORE = 0.010
PAD_AFTER = 0.040
GAP_MIN_S = 0.050
MAX_CUTS = 9
FADE_IN = 0.005
FADE_OUT = 0.030
INSTALL = "ffmpeg not found: winget install ffmpeg (or set FFMPEG to the ffmpeg executable)"


# ---------- tools ----------

def _missing():
    print(INSTALL, file=sys.stderr)
    sys.exit(2)


def ffmpeg_path():
    """FFMPEG env var (if the file exists), then PATH; neither: one line naming the install, exit 2."""
    env = os.environ.get("FFMPEG")
    if env and os.path.isfile(env):
        return env
    found = shutil.which("ffmpeg")
    if found:
        return found
    _missing()


def ffprobe_path(ffmpeg=None):
    """FFPROBE env var, then ffprobe beside the resolved ffmpeg, then PATH."""
    env = os.environ.get("FFPROBE")
    if env and os.path.isfile(env):
        return env
    ffmpeg = ffmpeg or ffmpeg_path()
    folder = os.path.dirname(os.path.abspath(ffmpeg))
    for name in ("ffprobe.exe", "ffprobe"):
        p = os.path.join(folder, name)
        if os.path.isfile(p):
            return p
    found = shutil.which("ffprobe")
    if found:
        return found
    print("ffprobe not found beside ffmpeg: winget install ffmpeg (or set FFPROBE)", file=sys.stderr)
    sys.exit(2)


def probe(path):
    """(sample_rate, channels, duration_s) of the first audio stream."""
    out = subprocess.run([ffprobe_path(), "-v", "error", "-select_streams", "a:0",
                          "-show_entries", "stream=sample_rate,channels:format=duration", "-of", "json", path],
                         capture_output=True)
    if out.returncode != 0:
        raise SystemExit(f"ffprobe failed on {path}: {out.stderr.decode(errors='replace').strip()}")
    info = json.loads(out.stdout.decode("utf-8"))
    st = (info.get("streams") or [{}])[0]
    if "sample_rate" not in st:
        raise SystemExit(f"no audio stream in {path}")
    dur = float((info.get("format") or {}).get("duration") or 0.0)
    return int(st["sample_rate"]), int(st.get("channels", 1)), dur


def decode(path, rate=RATE, mono=True):
    """Decode through ffmpeg to float32. rate=None keeps the source rate; mono=False keeps its channels
    (interleaved). Returns (array('f') samples, rate, channels)."""
    if not os.path.isfile(path):
        raise SystemExit(f"no such file: {path}")
    ffmpeg = ffmpeg_path()
    channels = 1
    if rate is None or not mono:
        src_rate, src_ch, _ = probe(path)
        rate = rate or src_rate
        channels = 1 if mono else src_ch
    cmd = [ffmpeg, "-v", "error", "-i", path, "-vn", "-ac", str(channels), "-ar", str(rate), "-f", "f32le", "-"]
    out = subprocess.run(cmd, capture_output=True)
    if out.returncode != 0:
        raise SystemExit(f"ffmpeg could not decode {path}: {out.stderr.decode(errors='replace').strip()}")
    data = out.stdout[: len(out.stdout) // 4 * 4]
    samples = array("f")
    samples.frombytes(data)
    if sys.byteorder == "big":
        samples.byteswap()
    return samples, rate, channels


# ---------- measures ----------

def _db(x):
    return 20.0 * math.log10(x) if x > 0 else FLOOR_DB


def envelope(samples, rate, frame_ms=FRAME_MS):
    """10 ms RMS frames in dBFS (frame i starts at i*frame_ms); a frame of zeros is FLOOR_DB."""
    hop = rate * frame_ms / 1000.0
    n = len(samples)
    count = int(math.ceil(n / hop)) if n else 0
    env = []
    for i in range(count):
        a, b = int(round(i * hop)), min(n, int(round((i + 1) * hop)))
        if b <= a:
            env.append(FLOOR_DB)
            continue
        s = 0.0
        for k in range(a, b):
            v = samples[k]
            s += v * v
        env.append(max(FLOOR_DB, _db(math.sqrt(s / (b - a)))))
    return env


def _threshold(env, peak_db=None):
    if peak_db is None:
        peak_db = max(env) if env else FLOOR_DB
    return max(peak_db - SILENCE_BELOW_PEAK, SILENCE_MIN_DB)


def onsets(env, frame_ms=FRAME_MS):
    """Seconds of each frame rising >= 9 dB over the minimum of the previous 50 ms, >= 60 ms after the
    last onset, and not itself silent."""
    fs = frame_ms / 1000.0
    look = max(1, int(round(ONSET_LOOKBACK_MS / frame_ms)))
    quiet = _threshold(env)
    found, last = [], None
    for i, v in enumerate(env):
        if v < quiet:
            continue
        prev = env[max(0, i - look):i]
        base = min(prev) if prev else FLOOR_DB
        if v - base >= ONSET_RISE_DB and (last is None or (i - last) * fs >= ONSET_MIN_GAP_S - 1e-9):
            found.append(round(i * fs, 4))
            last = i
    return found


def silences(env, peak_db=None, frame_ms=FRAME_MS):
    """Silence = below max(peak - 45 dB, -60 dBFS). Returns (head_s, tail_s, gaps) where gaps are
    inner quiet runs of at least 50 ms as (start_s, end_s). peak_db None = the envelope's peak."""
    fs = frame_ms / 1000.0
    th = _threshold(env, peak_db)
    loud = [i for i, v in enumerate(env) if v >= th]
    if not loud:
        d = round(len(env) * fs, 4)
        return d, d, []
    first, last = loud[0], loud[-1]
    head = round(first * fs, 4)
    tail = round((len(env) - 1 - last) * fs, 4)
    gaps, run = [], None
    for i in range(first, last + 1):
        if env[i] < th:
            run = i if run is None else run
        elif run is not None:
            if (i - run) * fs >= GAP_MIN_S - 1e-9:
                gaps.append((round(run * fs, 4), round(i * fs, 4)))
            run = None
    return head, tail, gaps


def bursts(env, onset_list, frame_ms=FRAME_MS):
    """One (start_s, length_s) per onset: from the onset to the first frame 20 dB under that burst's
    peak (or the next onset), padded 10 ms before and 40 ms after."""
    fs = frame_ms / 1000.0
    total = len(env) * fs
    out = []
    idx = [int(round(t / fs)) for t in onset_list]
    for k, i0 in enumerate(idx):
        i1 = idx[k + 1] if k + 1 < len(idx) else len(env)
        seg = env[i0:i1] or [env[min(i0, len(env) - 1)]]
        pk_i = i0 + seg.index(max(seg))
        pk = env[pk_i]
        end = i1
        for j in range(pk_i + 1, i1):
            if env[j] <= pk - BURST_DROP_DB:
                end = j
                break
        start = max(0.0, i0 * fs - PAD_BEFORE)
        stop = min(total, end * fs + PAD_AFTER)
        out.append((round(start, 4), round(stop - start, 4)))
    return out


def seam(path):
    """Loop seam on the source's own rate and channels: level jump (dB, last vs first 10 ms), sample step
    per channel at the wrap, and a suggested loop end (exclusive) at a channel-0 zero crossing near the end
    that rises or falls like the start does."""
    samples, rate, ch = decode(path, rate=None, mono=False)
    n = len(samples) // ch
    if n < 2:
        raise SystemExit(f"too short for a seam: {path}")
    win = max(1, int(rate * FRAME_MS / 1000))

    def rms(a, b):
        s = sum(samples[k] * samples[k] for k in range(a * ch, b * ch))
        return _db(math.sqrt(s / max(1, (b - a) * ch)))

    jump = abs(rms(max(0, n - win), n) - rms(0, min(n, win)))
    step = [round(abs(samples[(n - 1) * ch + c] - samples[c]), 5) for c in range(ch)]
    c0 = lambda i: samples[i * ch]
    rising = c0(min(1, n - 1)) >= c0(0)
    search = max(2, int(rate * 0.1))
    best, any_cross = None, None
    for e in range(n - 1, max(0, n - search), -1):
        a, b = c0(e - 1), c0(e)
        if (a < 0 <= b) or (a > 0 >= b):
            any_cross = any_cross or e
            if (a < b) == rising:
                best = e
                break
    end = best or any_cross or n
    step_after = [round(abs(samples[(end - 1) * ch + c] - samples[c]), 5) for c in range(ch)]
    return {"rate": rate, "channels": ch, "jump_db": round(jump, 2), "step": step,
            "click": max(step) > 0.05 or jump > 3.0,
            "suggested_end_sample": end, "suggested_end": round(end / rate, 6),
            "step_at_suggested_end": step_after}


def analyze_file(path, loop=False):
    samples, rate, _ = decode(path)
    peak = max((abs(v) for v in samples), default=0.0)
    peak_db = round(_db(peak), 2)
    env = envelope(samples, rate)
    on = onsets(env)
    head, tail, gaps = silences(env, peak_db)
    th = _threshold(env, peak_db)
    loud = [10 ** (v / 10.0) for v in env if v >= th]
    loudness = round(10 * math.log10(sum(loud) / len(loud)), 2) if loud else FLOOR_DB
    entry = {"path": _rel(path), "duration": round(len(samples) / rate, 4), "rate": rate, "frame_ms": FRAME_MS,
             "peak_db": peak_db, "loudness_db": loudness, "silence_db": round(th, 2),
             "head_silence": head, "tail_silence": tail, "onsets": on, "bursts": bursts(env, on),
             "gaps": gaps, "envelope": [round(v, 1) for v in env]}
    if loop:
        entry["seam"] = seam(path)
    return entry


# ---------- recipes ----------

def _get(entry, *keys):
    for k in keys:
        if entry and k in entry:
            return entry[k]
    return None


def _start(value, entry, where):
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str) and value.startswith("onset:"):
        ons = _get(entry, "onsets")
        if ons is None:
            raise SystemExit(f"{where}: '{value}' needs an analysis with onsets")
        try:
            n = int(value.split(":", 1)[1])
        except ValueError:
            raise SystemExit(f"{where}: bad onset reference '{value}'")
        if n < 0 or n >= len(ons):
            raise SystemExit(f"{where}: '{value}' names onset {n} (0-based) but the source has {len(ons)} onset(s)")
        return max(0.0, ons[n] - PAD_BEFORE)
    if value == "after_head":
        head = _get(entry, "head_silence", "head_s", "head")
        if head is None:
            raise SystemExit(f"{where}: 'after_head' needs an analysis with head_silence")
        return float(head)
    raise SystemExit(f"{where}: start must be seconds, 'onset:N' or 'after_head', not {value!r}")


def _concrete(cut, start, length, where):
    tempo, rate = float(cut.get("tempo", 1.0)), float(cut.get("rate", 1.0))
    loops = int(cut.get("loop_times", 1))
    if tempo <= 0 or rate <= 0 or loops < 1:
        raise SystemExit(f"{where}: tempo and rate must be > 0 and loop_times >= 1")
    if length is None or length <= 0:
        raise SystemExit(f"{where}: length must be > 0")
    return {"letter": cut.get("letter"), "desc": str(cut.get("desc", "cut")), "start": round(start, 6),
            "length": round(length, 6), "tempo": tempo, "rate": rate, "gain_db": float(cut.get("gain_db", 0.0)),
            "fade_in": float(cut.get("fade_in", FADE_IN)), "fade_out": float(cut.get("fade_out", FADE_OUT)),
            "loop_times": loops, "lowpass": float(cut.get("lowpass", 0.0))}


def resolve_recipe(recipe_moment, analysis_entry, name="moment"):
    """Turn one moment's recipe into concrete cuts (numbers only). Exits non-zero on any bad reference."""
    cuts_in = recipe_moment.get("cuts") or []
    if not cuts_in:
        raise SystemExit(f"{name}: no cuts")
    dur = _get(analysis_entry, "duration")
    out, explicit = [], set()
    for k, cut in enumerate(cuts_in):
        where = f"{name} cut {cut.get('letter') or k + 1}"
        if cut.get("slices") is not None:
            if cut["slices"] != "onsets":
                raise SystemExit(f"{where}: slices must be \"onsets\"")
            bs = _get(analysis_entry, "bursts")
            if bs is None:
                ons, env = _get(analysis_entry, "onsets"), _get(analysis_entry, "envelope")
                if ons is None or env is None:
                    raise SystemExit(f"{where}: slices need an analysis with onsets and envelope")
                bs = bursts(env, ons, _get(analysis_entry, "frame_ms") or FRAME_MS)
            if not bs:
                raise SystemExit(f"{where}: slices asked for but the source has no onsets")
            cap = min(MAX_CUTS, int(cut.get("max_slices", MAX_CUTS)))
            if len(bs) > cap:
                print(f"{name}: {len(bs)} bursts, capped to the first {cap}", file=sys.stderr)
                bs = bs[:cap]
            for j, (s, l) in enumerate(bs):
                c = _concrete(dict(cut, letter=None), s, l, f"{where} slice {j + 1}")
                c["desc"] = f"{c['desc']}-{j + 1}"
                c["slice"] = j + 1
                out.append(c)
            continue
        if cut.get("seam_preview") is not None:
            side = float(cut["seam_preview"])
            sm = _get(analysis_entry, "seam") or {}
            end = cut.get("loop_end", sm.get("suggested_end", dur))
            if end is None:
                raise SystemExit(f"{where}: seam_preview needs loop_end or an analysis with a seam or duration")
            end = float(end)
            if side <= 0 or side > end:
                raise SystemExit(f"{where}: seam_preview {side} s does not fit a loop of {end} s")
            c = _concrete(cut, 0.0, side, where)
            c.update({"seam_preview": side, "loop_end": end, "loop_end_sample": sm.get("suggested_end_sample")
                      if "loop_end" not in cut else None})
            out.append(c)
            continue
        start = _start(cut.get("start", 0.0), analysis_entry, where)
        length = cut.get("length")
        if length is None:
            if dur is None:
                raise SystemExit(f"{where}: no length and no analysed duration")
            length = dur - start
        length = float(length)
        if dur is not None:
            if start >= dur:
                raise SystemExit(f"{where}: start {start:.3f} s is past the end ({dur:.3f} s)")
            if start + length > dur + 0.02:
                raise SystemExit(f"{where}: {start:.3f} + {length:.3f} s runs past the end ({dur:.3f} s)")
        c = _concrete(cut, start, length, where)
        layers = []
        for n, ly in enumerate(cut.get("layers") or []):
            ls, lr = _start(ly.get("start", 0.0), analysis_entry, f"{where} layer {n + 1}"), float(ly.get("rate", 1.0))
            ll = length * lr / c["rate"]  # trimmed so the layer plays as long as the main cut
            if lr <= 0 or (dur is not None and ls + ll > dur + 0.02):
                raise SystemExit(f"{where} layer {n + 1}: start {ls:.3f} + {ll:.3f} s at rate {lr:g} runs past the end")
            layers.append({"start": ls, "length": ll, "rate": lr, "gain_db": float(ly.get("gain_db", 0.0))})
        if layers:
            c["layers"] = layers
        out.append(c)
    for c in out:
        if c["letter"]:
            if c["letter"] in explicit:
                raise SystemExit(f"{name}: letter {c['letter']} used twice")
            explicit.add(c["letter"])
    free = (ch for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" if ch not in explicit)
    for c in out:
        if not c["letter"]:
            c["letter"] = next(free)
    if len(out) > MAX_CUTS:
        raise SystemExit(f"{name}: {len(out)} cuts, at most {MAX_CUTS} per moment (compare_page's limit)")
    out.sort(key=lambda c: c["letter"])
    return out


def out_length(cut):
    """Seconds the rendered file plays: length / tempo / rate x loop_times (a seam preview: twice its side)."""
    if cut.get("seam_preview"):
        return 2 * cut["seam_preview"]
    return cut["length"] / cut["tempo"] / cut["rate"] * cut["loop_times"]


def _atempo(t):
    parts = []
    while t > 2.0 + 1e-9:
        parts.append("atempo=2.0")
        t /= 2.0
    while t < 0.5 - 1e-9:
        parts.append("atempo=0.5")
        t /= 0.5
    if abs(t - 1.0) > 1e-9:
        parts.append(f"atempo={t:.6f}")
    return parts


def _tail_filters(cut, one_len, source_rate):
    f = []
    if abs(cut["rate"] - 1.0) > 1e-9:
        f += [f"asetrate={int(round(source_rate * cut['rate']))}", f"aresample={source_rate}"]
    f += _atempo(cut["tempo"])
    if cut.get("lowpass"):  # Hz: cuts the high splash so a pour sounds thicker (designer, 2026-12-02)
        f.append(f"lowpass=f={cut['lowpass']:g}")
    if cut["gain_db"]:
        f.append(f"volume={cut['gain_db']:g}dB")
    if cut["fade_in"] > 0:
        f.append(f"afade=t=in:st=0:d={min(cut['fade_in'], one_len):.4f}")
    if cut["fade_out"] > 0:
        d = min(cut["fade_out"], one_len)
        f.append(f"afade=t=out:st={max(0.0, one_len - d):.4f}:d={d:.4f}")
    return f


def ffmpeg_args(ffmpeg, source, cut, source_rate, out_path):
    """The ffmpeg command (a list) rendering one concrete cut to OGG Vorbis. Filter order: trim, rate,
    tempo, volume, fades, loop; a seam preview is two trims joined with concat."""
    head = [ffmpeg, "-v", "error", "-y", "-i", source, "-vn"]
    tail = ["-c:a", "libvorbis", "-q:a", "5", out_path]
    if cut.get("seam_preview"):
        side, end = cut["seam_preview"], cut["loop_end"]
        if cut.get("loop_end_sample"):
            e = int(cut["loop_end_sample"])
            a = f"atrim=start_sample={max(0, e - int(round(side * source_rate)))}:end_sample={e}"
        else:
            a = f"atrim=start={max(0.0, end - side):.6f}:end={end:.6f}"
        b = f"atrim=start=0:duration={side:.6f}"
        post = ",".join(_tail_filters(dict(cut, rate=1.0, tempo=1.0), 2 * side, source_rate)) or "anull"
        graph = (f"[0:a]asplit=2[x][y];[x]{a},asetpts=N/SR/TB[p];[y]{b},asetpts=N/SR/TB[q];"
                 f"[p][q]concat=n=2:v=0:a=1[c];[c]{post}[out]")
        return head + ["-filter_complex", graph, "-map", "[out]"] + tail
    one = cut["length"] / cut["tempo"] / cut["rate"]
    if cut.get("layers"):  # the main cut plus offset copies of the source, mixed, then the shared tail and loop
        def branch(i, s, l, r, g):
            b = [f"atrim=start={s:.6f}:duration={l:.6f}", "asetpts=N/SR/TB"]
            if abs(r - 1.0) > 1e-9:
                b += [f"asetrate={int(round(source_rate * r))}", f"aresample={source_rate}"]
            if g:
                b.append(f"volume={g:g}dB")
            return f"[s{i}]" + ",".join(b) + f"[b{i}]"
        ls = cut["layers"]
        parts = [branch(0, cut["start"], cut["length"], cut["rate"], 0.0)]
        parts += [branch(i + 1, ly["start"], ly["length"], ly["rate"], ly["gain_db"]) for i, ly in enumerate(ls)]
        n = len(ls) + 1
        post = _tail_filters(dict(cut, rate=1.0), one, source_rate)
        if cut["loop_times"] > 1:
            post.append(f"aloop=loop={cut['loop_times'] - 1}:size={int(round(one * source_rate))}")
        graph = (f"[0:a]asplit={n}" + "".join(f"[s{i}]" for i in range(n)) + ";" + ";".join(parts) + ";"
                 + "".join(f"[b{i}]" for i in range(n)) + f"amix=inputs={n}:duration=first:normalize=0"
                 + ("," + ",".join(post) if post else "") + "[out]")
        return head + ["-filter_complex", graph, "-map", "[out]"] + tail
    f = [f"atrim=start={cut['start']:.6f}:duration={cut['length']:.6f}", "asetpts=N/SR/TB"]
    f += _tail_filters(cut, one, source_rate)
    if cut["loop_times"] > 1:
        f.append(f"aloop=loop={cut['loop_times'] - 1}:size={int(round(one * source_rate))}")
    return head + ["-af", ",".join(f)] + tail


def describe(cut, source):
    """One notes.json line: the source, the cut's start and length, the processing in words."""
    if cut.get("seam_preview"):
        s = cut["seam_preview"]
        words = [f"seam preview: the last {s:g} s before the loop end at {cut['loop_end']:.3f} s, then the first {s:g} s"]
    else:
        words = [f"start {cut['start']:.3f} s, length {cut['length']:.3f} s"]
        if cut["tempo"] != 1.0:
            words.append(f"tempo x{cut['tempo']:g} (pitch kept)")
        if cut["rate"] != 1.0:
            words.append(f"rate x{cut['rate']:g} ({'pitch and speed up' if cut['rate'] > 1 else 'pitch and speed down'})")
    if cut["gain_db"]:
        words.append(f"{cut['gain_db']:+g} dB")
    words.append(f"fade in {cut['fade_in'] * 1000:g} ms, out {cut['fade_out'] * 1000:g} ms")
    if cut["loop_times"] > 1:
        words.append(f"looped {cut['loop_times']}x")
    if cut.get("lowpass"):
        words.append(f"low-pass {cut['lowpass']:g} Hz")
    for ly in cut.get("layers") or []:
        words.append(f"layered with a copy from {ly['start']:.3f} s at rate x{ly['rate']:g}, {ly['gain_db']:+g} dB")
    words.append(f"plays {out_length(cut):.2f} s")
    return f"{_rel(source)}: " + "; ".join(words)


# ---------- output ----------

def _rel(path):
    p = os.path.abspath(path)
    try:
        r = os.path.relpath(p, REPO)
    except ValueError:
        return p.replace("\\", "/")
    return (p if r.startswith("..") else r).replace("\\", "/")


def _key(path):
    return os.path.normcase(os.path.abspath(path))


def _inside_repo(path):
    p = os.path.normcase(os.path.abspath(path))
    roots = [os.path.normcase(REPO), os.path.normcase(os.path.realpath(tempfile.gettempdir()))]  # temp: the tests' throwaway folders
    if not any(p == r or p.startswith(r + os.sep) for r in roots):
        print(f"outputs must be inside the repo ({REPO}): {path}", file=sys.stderr)
        sys.exit(2)


def svg(env, onset_list, head, tail, gaps, frame_ms=FRAME_MS, title=""):
    """Waveform SVG: the dB envelope (-60..0), onset ticks, silence shaded. Fixed mid-tone colours so it
    reads on light and dark pages (an <img> gets no currentColor)."""
    w, h, lo = 600, 120, -60.0
    fs = frame_ms / 1000.0
    total = max(fs, len(env) * fs)
    x = lambda t: round(t / total * w, 1)
    y = lambda d: round(h - 4 - (max(lo, min(0.0, d)) - lo) / -lo * (h - 8), 1)
    n = len(env)
    pts = []
    buckets = min(n, w) or 1
    for b in range(buckets):
        a, e = b * n // buckets, max(b * n // buckets + 1, (b + 1) * n // buckets)
        seg = env[a:e] or [lo]
        pts.append(f"{x((a + (e - a) / 2) * fs)},{y(max(seg))}")
    shade = [(0.0, head), (total - tail, total)] + [tuple(g) for g in gaps]
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img">',
             f"<title>{_esc(title)}</title>"]
    for s, e in shade:
        if e > s:
            parts.append(f'<rect x="{x(s)}" y="0" width="{max(0.5, x(e) - x(s))}" height="{h}" fill="#8a8a8a" fill-opacity="0.22"/>')
    for d in (-12, -24, -36, -48):
        parts.append(f'<line x1="0" x2="{w}" y1="{y(d)}" y2="{y(d)}" stroke="#8a8a8a" stroke-opacity="0.25" stroke-width="0.5"/>')
    for t in onset_list:
        parts.append(f'<line x1="{x(t)}" x2="{x(t)}" y1="0" y2="{h}" stroke="#e0a020" stroke-width="1.2"/>')
    if pts:
        parts.append(f'<polyline points="{" ".join(pts)}" fill="none" stroke="#3f8fd8" stroke-width="1.5" stroke-linejoin="round"/>')
    parts.append(f'<text x="{w - 4}" y="12" text-anchor="end" font-family="sans-serif" font-size="10" fill="#8a8a8a">{total:.2f} s</text>')
    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def _esc(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def _write(path, text):
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


def _report(entries):
    rows = ["| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |",
            "|---|---|---|---|---|---|---|---|---|"]
    for e in entries:
        on = e["onsets"]
        ons = f"{len(on)}" + (f": {', '.join(f'{t:.2f}' for t in on[:6])}{' ...' if len(on) > 6 else ''}" if on else "")
        sm = e.get("seam")
        seam_txt = (f"jump {sm['jump_db']} dB, step {'/'.join(str(s) for s in sm['step'])}, end {sm['suggested_end']:.3f} s"
                    f"{' (click)' if sm['click'] else ''}") if sm else "-"
        rows.append(f"| `{e['path']}` | {e['duration']:.3f} | {e['peak_db']} | {e['loudness_db']} | {e['head_silence']:.3f} | "
                    f"{e['tail_silence']:.3f} | {ons} | {len(e['gaps'])} | {seam_txt} |")
    return ("# SFX analysis\n\nMade by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below "
            "max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.\n\n" + "\n".join(rows) + "\n")


def cmd_analyze(a):
    ffmpeg_path()
    _inside_repo(a.out)
    loops = {_key(p) for p in a.loop}
    missing = [f for f in a.files if not os.path.isfile(f)]
    if missing:
        raise SystemExit("no such file: " + ", ".join(missing))
    os.makedirs(a.out, exist_ok=True)
    entries, stems = [], {}
    for f in a.files:
        e = analyze_file(f, loop=_key(f) in loops)
        stem = os.path.splitext(os.path.basename(f))[0]
        if stem in stems:
            stems[stem] += 1
            stem = f"{stem}-{stems[stem]}"
        else:
            stems[stem] = 1
        e["svg"] = stem + ".svg"
        _write(os.path.join(a.out, e["svg"]), svg(e["envelope"], e["onsets"], e["head_silence"], e["tail_silence"],
                                                  e["gaps"], title=e["path"]))
        entries.append(e)
        print(f"{e['path']}: {e['duration']:.2f} s, peak {e['peak_db']} dBFS, {len(e['onsets'])} onset(s)")
    with open(os.path.join(a.out, "analysis.json"), "w", encoding="utf-8") as fh:
        json.dump({"tool": "_tools/sfx_cuts.py", "rate": RATE, "frame_ms": FRAME_MS,
                   "files": {e["path"]: e for e in entries}}, fh, indent=1)
    _write(os.path.join(a.out, "report.md"), _report(entries))
    print(f"wrote {_rel(a.out)}/analysis.json, report.md and {len(entries)} SVG(s)")


def _find_source(src, recipes_dir):
    for base in (os.getcwd(), REPO, recipes_dir):
        p = os.path.join(base, src)
        if os.path.isfile(p):
            return os.path.abspath(p)
    raise SystemExit(f"recipe source not found: {src}")


def cmd_render(a):
    ffmpeg = ffmpeg_path()
    _inside_repo(a.out)
    recipes = json.load(open(a.recipes, encoding="utf-8"))
    rdir = os.path.dirname(os.path.abspath(a.recipes))
    known = {}
    if a.analysis:
        for e in json.load(open(a.analysis, encoding="utf-8"))["files"].values():
            known[_key(os.path.join(REPO, e["path"]))] = e
    plan = []  # everything resolved before ffmpeg runs
    for moment, rec in recipes.items():
        if moment.startswith("_"):
            continue
        if not isinstance(rec, dict) or "source" not in rec:
            raise SystemExit(f"{moment}: needs a source")
        src = _find_source(rec["source"], rdir)
        entry = known.get(_key(src))
        if entry is None:
            entry = analyze_file(src, loop=bool(rec.get("loop")))
        elif rec.get("loop") and "seam" not in entry:
            entry = dict(entry, seam=seam(src))
        cuts = resolve_recipe(rec, entry, moment)
        rate, _, _ = probe(src)
        plan.append((moment, src, rate, cuts))
    for moment, src, rate, cuts in plan:
        folder = os.path.join(a.out, moment)
        os.makedirs(folder, exist_ok=True)
        notes = {}
        for c in cuts:
            desc = "".join(ch if ch.isalnum() or ch in "-_" else "-" for ch in c["desc"]).strip("-") or "cut"
            name = f"{c['letter']}_{desc}.ogg"
            path = os.path.join(folder, name)
            r = subprocess.run(ffmpeg_args(ffmpeg, src, c, rate, path), capture_output=True)
            if r.returncode != 0:
                raise SystemExit(f"ffmpeg failed on {moment}/{name}: {r.stderr.decode(errors='replace').strip()}")
            samples, srate, _ = decode(path)
            env = envelope(samples, srate)
            on = onsets(env)
            head, tail, gaps = silences(env)
            _write(os.path.join(folder, os.path.splitext(name)[0] + ".svg"),
                   svg(env, on, head, tail, gaps, title=f"{moment} {name}"))
            notes[name] = describe(c, src)
            print(f"{moment}/{name}: {len(samples) / srate:.3f} s (expected {out_length(c):.3f})")
        with open(os.path.join(folder, "notes.json"), "w", encoding="utf-8") as fh:
            json.dump(notes, fh, indent=1, ensure_ascii=False)
    print(f"rendered {sum(len(p[3]) for p in plan)} cut(s) in {len(plan)} moment(s) under {_rel(a.out)}")


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("analyze", help="measure files")
    s.add_argument("files", nargs="+")
    s.add_argument("--out", required=True)
    s.add_argument("--loop", action="append", default=[], help="file to measure the loop seam of (repeatable)")
    s = sub.add_parser("render", help="render recipe cuts")
    s.add_argument("recipes")
    s.add_argument("--out", required=True)
    s.add_argument("--analysis", help="analysis.json to resolve onset:N, after_head and slices")
    a = p.parse_args(argv)
    (cmd_analyze if a.cmd == "analyze" else cmd_render)(a)


if __name__ == "__main__":
    main()
