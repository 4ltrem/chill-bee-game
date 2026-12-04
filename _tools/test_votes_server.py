"""Tests for votes_server.py. Run: python -I _tools/test_votes_server.py"""
import http.client
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import votes_server  # noqa: E402

TMP = Path(tempfile.mkdtemp(prefix="votes_test_"))
ROOT = TMP / "root"
OUTSIDE = TMP / "outside"
DB = ROOT / "db" / "votes"
PAGE_TEXT = "<html><body>votes page</body></html>"


def setup():
    (ROOT / votes_server.PAGE).parent.mkdir(parents=True)
    (ROOT / votes_server.PAGE).write_text(PAGE_TEXT, encoding="utf-8")
    (ROOT / "shots").mkdir()
    (ROOT / "shots" / "a b.png").write_bytes(b"\x89PNGfake")
    (ROOT / "shots" / "s.py").write_text("print(1)", encoding="utf-8")
    OUTSIDE.mkdir()
    (OUTSIDE / "secret.png").write_bytes(b"secret")
    srv = votes_server.make_server(0, root=ROOT, db_dir=DB)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


def req(method, path, body=None, headers=None):
    c = http.client.HTTPConnection("127.0.0.1", PORT, timeout=10)
    c.request(method, path, body=body, headers=headers or {})
    r = c.getresponse()
    data = r.read()
    c.close()
    return r.status, r.getheader("Content-Type"), data


def t_page_served():
    s, ct, data = req("GET", "/")
    assert s == 200 and ct.startswith("text/html") and data.decode() == PAGE_TEXT, (s, ct)


def t_allowed_file_served():
    s, ct, data = req("GET", "/f/shots/a%20b.png")
    assert s == 200 and ct == "image/png" and data == b"\x89PNGfake", (s, ct)


def t_dotdot_404():
    for p in ("/f/../outside/secret.png", "/f/shots/%2e%2e/%2e%2e/outside/secret.png",
              "/f/shots/..%5C..%5Coutside%5Csecret.png"):
        assert req("GET", p)[0] == 404, p


def t_absolute_404():
    absp = str(OUTSIDE / "secret.png").replace("\\", "/")
    for p in ("/f//" + absp.lstrip("/"), "/f/" + absp, "/f/%2F" + absp.lstrip("/")):
        assert req("GET", p)[0] == 404, p


def t_outside_root_404():
    link = ROOT / "out"
    try:
        os.symlink(OUTSIDE, link, target_is_directory=True)
    except (OSError, NotImplementedError):
        if os.name == "nt":  # a directory junction needs no admin rights
            subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(OUTSIDE)],
                           check=False, capture_output=True)
    assert (link / "secret.png").is_file(), "could not link root/out to outside dir"
    try:
        assert req("GET", "/f/out/secret.png")[0] == 404
    finally:
        os.rmdir(link) if os.name == "nt" else os.unlink(link)
    assert req("GET", "/f/%2e%2e/outside/secret.png")[0] == 404


def t_py_404():
    assert req("GET", "/f/shots/s.py")[0] == 404


def t_dir_and_other_404():
    for p in ("/f/shots", "/f/shots/", "/nope", "/api/votes/x"):
        assert req("GET", p)[0] == 404, p
    assert req("POST", "/other", body=b"{}")[0] == 404


def t_post_writes_mirror_file():
    doc = {"file": "a.png", "note": "été", "question": "q1", "updatedAt": 1, "vote": "A"}
    s, _, data = req("POST", "/api/votes/q1_v2", body=json.dumps(doc).encode(),
                     headers={"Content-Type": "application/json"})
    assert s == 200 and json.loads(data) == {"ok": True}, (s, data)
    f = DB / "q1_v2.json"
    text = f.read_text(encoding="utf-8")
    assert json.loads(text) == doc and "\n  " in text
    s, _, data = req("GET", "/api/votes")
    assert s == 200 and json.loads(data)["q1_v2"] == doc


def t_colon_id_round_trip():
    doc = {"vote": "B"}
    assert req("POST", "/api/votes/a:b", body=json.dumps(doc).encode())[0] == 200
    assert (DB / "a%3Ab.json").is_file()
    assert not any(":" in p.name for p in DB.iterdir())
    s, _, data = req("GET", "/api/votes")
    got = json.loads(data)
    assert s == 200 and got["a:b"] == doc and "a%3Ab" not in got, got


def t_bad_id_400():
    for vid in ("..", ".", "a%2Fb", "a%20b", "x" * 201, "", "a%5Cb"):
        assert req("POST", "/api/votes/" + vid, body=b"{}")[0] == 400, vid


def t_bad_body_400():
    assert req("POST", "/api/votes/ok", body=b"not json")[0] == 400
    assert req("POST", "/api/votes/ok", body=b"[1,2]")[0] == 400
    assert not (DB / "ok.json").exists()


def t_oversize_400():
    big = json.dumps({"note": "x" * (64 * 1024)}).encode()
    assert req("POST", "/api/votes/big", body=big)[0] == 400
    assert not (DB / "big.json").exists()


def t_binds_localhost():
    assert SRV.server_address[0] == "127.0.0.1"


TESTS = [t_page_served, t_allowed_file_served, t_dotdot_404, t_absolute_404,
         t_outside_root_404, t_py_404, t_dir_and_other_404, t_post_writes_mirror_file,
         t_colon_id_round_trip,
         t_bad_id_400, t_bad_body_400, t_oversize_400, t_binds_localhost]

if __name__ == "__main__":
    SRV = setup()
    PORT = SRV.server_address[1]
    passed = failed = 0
    try:
        for t in TESTS:
            try:
                t()
                passed += 1
                print(f"PASS {t.__name__}")
            except Exception as e:  # noqa: BLE001
                failed += 1
                print(f"FAIL {t.__name__}: {type(e).__name__}: {e}")
    finally:
        SRV.shutdown()
        SRV.server_close()
        shutil.rmtree(TMP, ignore_errors=True)
    print(f"{passed} passed, {failed} failed")
    sys.exit(1 if failed else 0)
