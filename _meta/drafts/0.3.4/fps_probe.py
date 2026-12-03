"""C17 web FPS probe: serve game/builds/web with itch's COOP/COEP headers, open it in the installed Edge
(headed, real GPU) at 720x1280 through Playwright, run a list of steps, and print FPS per measured view.

    python -I _meta/drafts/0.3.4/fps_probe.py "wait:20;shot:farm;fps:farm;click:360,1150;wait:3;shot:zoom1;fps:zoom1"

Steps (';'-separated): wait:S, click:X,Y, drag:X1,Y1,X2,Y2[,MS], shot:NAME, fps:NAME[,S] (default 5 s).
Shots go to _meta/drafts/0.3.4/fps/. FPS = requestAnimationFrame callbacks per second (Godot's web loop runs on rAF),
with the 95th-percentile and worst frame times.
"""
import functools
import http.server
import json
import os
import sys
import threading
import time

from playwright.sync_api import sync_playwright

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
WEB = os.path.join(REPO, "game", "builds", "web")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fps")

RAF = """
window.__frames = [];
(function tick(t){ window.__frames.push(t); if (window.__frames.length > 20000) window.__frames.splice(0, 10000);
  requestAnimationFrame(tick); })(performance.now());
"""

MEASURE = """async (secs) => {
  const start = performance.now();
  await new Promise(r => setTimeout(r, secs * 1000));
  const f = window.__frames.filter(t => t >= start);
  const d = []; for (let i = 1; i < f.length; i++) d.push(f[i] - f[i-1]);
  d.sort((a, b) => a - b);
  const span = (f[f.length-1] - f[0]) / 1000;
  return {fps: (f.length - 1) / span, p95_ms: d[Math.floor(d.length * 0.95)], worst_ms: d[d.length-1], frames: f.length};
}"""

SPAN = """(name) => {
  const start = window['__mark_' + name];
  const f = window.__frames.filter(t => t >= start);
  const d = []; for (let i = 1; i < f.length; i++) d.push(f[i] - f[i-1]);
  d.sort((a, b) => a - b);
  const span = (f[f.length-1] - f[0]) / 1000;
  const long = []; for (let i = 1; i < f.length; i++) if (f[i] - f[i-1] > 50) long.push(Math.round(f[i-1] - start) + ':' + Math.round(f[i] - f[i-1]));
  console.log('long frames ' + name + ' (ms after mark:length) ' + long.join(' '));
  window.__long = long.join(' ');
  return {fps: (f.length - 1) / span, p95_ms: d[Math.floor(d.length * 0.95)], worst_ms: d[d.length-1], frames: f.length, long50: long.length};
}"""

GPU = """() => { const c = document.createElement('canvas'); const g = c.getContext('webgl2') || c.getContext('webgl');
  if (!g) return 'no webgl'; const e = g.getExtension('WEBGL_debug_renderer_info');
  return e ? g.getParameter(e.UNMASKED_RENDERER_WEBGL) : g.getParameter(g.RENDERER); }"""


class Isolated(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()

    def log_message(self, *args):
        pass


def main():
    steps = [s.strip() for s in (sys.argv[1] if len(sys.argv) > 1 else "wait:20;shot:farm;fps:farm").split(";") if s.strip()]
    os.makedirs(OUT, exist_ok=True)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Isolated, directory=WEB))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_address[1]}/index.html"
    results = {}
    with sync_playwright() as p:
        browser = p.chromium.launch(channel="msedge", headless=False, args=["--disable-frame-rate-limit"] if "--unlimited" in sys.argv else [])
        page = browser.new_page(viewport={"width": 720, "height": 1280}, device_scale_factor=1)
        page.add_init_script(RAF)
        cpu = next((float(a.split("=")[1]) for a in sys.argv if a.startswith("--cpu=")), 1.0)
        if cpu > 1.0:   # CPU throttle (CDP), to stand in for a weaker laptop or phone
            page.context.new_cdp_session(page).send("Emulation.setCPUThrottlingRate", {"rate": cpu})
            print("cpu throttle:", cpu)
        page.goto(url)
        print("gpu:", page.evaluate(GPU))
        for step in steps:
            kind, _, arg = step.partition(":")
            if kind == "wait":
                time.sleep(float(arg))
            elif kind == "mark":   # mark:NAME ... span:NAME measures the frames between (over clicks and drags)
                page.evaluate(f"window.__mark_{arg} = performance.now()")
            elif kind == "span":
                r = page.evaluate(SPAN, arg)
                results[arg] = {k: round(v, 1) for k, v in r.items()}
                print(f"fps {arg} (span): {results[arg]}  long: {page.evaluate('window.__long')}")
            elif kind == "key":
                page.keyboard.press(arg)
            elif kind == "click":
                x, y = (float(v) for v in arg.split(","))
                page.mouse.click(x, y)
            elif kind == "drag":
                v = [float(a) for a in arg.split(",")]
                ms = v[4] if len(v) > 4 else 600
                page.mouse.move(v[0], v[1]); page.mouse.down()
                n = max(int(ms / 16), 2)
                for i in range(1, n + 1):
                    page.mouse.move(v[0] + (v[2] - v[0]) * i / n, v[1] + (v[3] - v[1]) * i / n)
                    time.sleep(ms / 1000 / n)
                page.mouse.up()
            elif kind == "shot":
                page.screenshot(path=os.path.join(OUT, f"{arg}.png"))
                print("shot:", os.path.relpath(os.path.join(OUT, f"{arg}.png"), REPO))
            elif kind == "fps":
                name, _, secs = arg.partition(",")
                r = page.evaluate(MEASURE, float(secs or 5))
                results[name] = {k: round(v, 1) for k, v in r.items()}
                print(f"fps {name}: {results[name]}")
        browser.close()
    server.shutdown()
    print(json.dumps(results))


if __name__ == "__main__":
    main()
