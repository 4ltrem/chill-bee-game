"""Local Design Votes server: serves the votes page and stores each vote as a JSON file.

Run: python -I _tools/votes_server.py [--port 8765]
Listens on 127.0.0.1 only: the page, `/f/<repo path>` for image and audio files under the repo root (an allow-list
of file types, no `..`, nothing outside the root), `GET /api/votes` and `POST /api/votes/<id>` (one JSON file per
vote). Settings (project.json `votes`): page (default reports/votes/design-votes.html), db_dir (default
reports/votes/db/votes), port (default 8765). Pairs with compare_page.py. Standard library only.
Tests: python -I _tools/test_loops.py
"""
import argparse
import json
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

ROOT = project.ROOT
PAGE = Path(project.get("votes.page", "reports/votes/design-votes.html"))
DB_DIR = Path(project.get("votes.db_dir", "reports/votes/db/votes"))
MAX_BODY = 64 * 1024
ID_RE = re.compile(r"[A-Za-z0-9_\-.~:@+]{1,200}")
MIME = {
    ".png": "image/png",
    ".svg": "image/svg+xml",
    ".gif": "image/gif",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
    ".ogg": "audio/ogg",
    ".mp3": "audio/mpeg",
    ".wav": "audio/wav",
    ".html": "text/html; charset=utf-8",
}


def valid_id(vid):
    return bool(ID_RE.fullmatch(vid)) and vid not in (".", "..")


def id_to_name(vid):
    """File name for an id: ':' would open an NTFS stream on Windows, so it is stored as %3A."""
    return vid.replace(":", "%3A") + ".json"


def name_to_id(stem):
    return stem.replace("%3A", ":")


def make_handler(root, db_dir):
    root = Path(root).resolve()
    db_dir = Path(db_dir)

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            pass

        def _send(self, code, body, ctype):
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def _json(self, code, obj):
            self._send(code, json.dumps(obj).encode("utf-8"), "application/json")

        def _404(self):
            self._send(404, b"not found", "text/plain")

        def _file(self, path, ctype):
            try:
                data = path.read_bytes()
            except OSError:
                return self._404()
            self._send(200, data, ctype)

        def do_GET(self):
            path = urlsplit(self.path).path
            if path == "/":
                return self._file(root / PAGE, MIME[".html"])
            if path == "/api/votes":
                out = {}
                if db_dir.is_dir():
                    for f in sorted(db_dir.glob("*.json")):
                        try:
                            out[name_to_id(f.stem)] = json.loads(f.read_text(encoding="utf-8"))
                        except (OSError, ValueError):
                            continue
                return self._json(200, out)
            if path.startswith("/f/"):
                rel = unquote(path[3:])
                ext = Path(rel).suffix.lower()
                if (not rel or ext not in MIME or ".." in rel
                        or rel.startswith(("/", "\\")) or Path(rel).is_absolute()
                        or Path(rel).drive):
                    return self._404()
                target = (root / rel).resolve()
                if not target.is_relative_to(root) or not target.is_file():
                    return self._404()
                return self._file(target, MIME[ext])
            self._404()

        def do_POST(self):
            path = urlsplit(self.path).path
            if not path.startswith("/api/votes/"):
                return self._404()
            vid = unquote(path[len("/api/votes/"):])
            if not valid_id(vid):
                return self._json(400, {"ok": False, "error": "bad id"})
            try:
                length = int(self.headers.get("Content-Length", ""))
            except ValueError:
                return self._json(400, {"ok": False, "error": "no length"})
            if length < 0 or length >= MAX_BODY:
                return self._json(400, {"ok": False, "error": "body too large"})
            raw = self.rfile.read(length)
            try:
                doc = json.loads(raw.decode("utf-8"))
            except (UnicodeDecodeError, ValueError):
                return self._json(400, {"ok": False, "error": "bad json"})
            if not isinstance(doc, dict):
                return self._json(400, {"ok": False, "error": "not an object"})
            db_dir.mkdir(parents=True, exist_ok=True)
            (db_dir / id_to_name(vid)).write_text(
                json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
            self._json(200, {"ok": True})

    return Handler


def make_server(port=8765, root=ROOT, db_dir=None):
    root = Path(root)
    if db_dir is None:
        db_dir = root / DB_DIR
    return ThreadingHTTPServer(("127.0.0.1", port), make_handler(root, db_dir))


def main(argv=None):
    ap = argparse.ArgumentParser(description="Serve Design Votes locally.")
    ap.add_argument("--port", type=int, default=int(project.get("votes.port", 8765)))
    args = ap.parse_args(argv)
    srv = make_server(args.port)
    print(f"Design Votes: http://127.0.0.1:{srv.server_address[1]}/  (Ctrl+C to stop)", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
