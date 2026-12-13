"""Tests for compare_page.py's local-votes mode (link srcs, the local db script, --relink-audio). Temp dirs only.

    python -I _tools/test_compare_page.py
    python -I _tools/py_tests.py --only test_compare_page   (the same tests as unittest cases)
"""
import contextlib, io, json, os, sys, tempfile, traceback, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # -I leaves the script's folder off sys.path
import compare_page as cp  # noqa: E402

PNG = b"\x89PNG\r\n\x1a\n" + b"\0" * 16
SVG = b'<svg xmlns="http://www.w3.org/2000/svg" width="4" height="1"></svg>'


def setup(root):
    """A fake repo: shots/a.png, shots/b.png, sfx/A_x.ogg, waves/A_x.svg, and a base vote page."""
    for rel, data in (("shots/a.png", PNG), ("shots/b.png", PNG), ("sfx/A_x.ogg", b"OggS"), ("waves/A_x.svg", SVG)):
        p = os.path.join(root, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(data)
    cp.ROOT = root
    base = os.path.join(root, "base.html")
    cp.main(["variants", os.path.join(root, "shots"), base, "--title", "Base"])
    return base


def read(p):
    return open(p, encoding="utf-8").read()


def t_add_writes_f_srcs(root):
    base = setup(root)
    out = os.path.join(root, "out.html")
    cp.main(["add", base, out, "--h1", "New", "--variants", os.path.join(root, "shots"), "nv", "New variants",
             "--audio", os.path.join(root, "sfx"), "snd", "Sounds", "--audio-images", os.path.join(root, "waves")])
    page = read(out)
    assert 'src="/f/shots/a.png"' in page, "PNG shot not linked"
    assert 'src="/f/waves/A_x.svg"' in page, "waveform SVG not linked"
    assert 'src="/f/sfx/A_x.ogg"' in page, "audio not linked"
    new_part = page[:page.index("Earlier questions")]
    assert "data:image" not in new_part, "a new section still inlines an image"
    assert not os.path.exists(out + ".files.json"), "link mode wrote a published-files json"
    assert not cp.AUDIO_FILES, "link mode added audio to AUDIO_FILES"
    assert "localDb()" in page and "/api/" in page, "local db adapter missing"


def t_add_inline_flag(root):
    base = setup(root)
    out = os.path.join(root, "out.html")
    cp.main(["add", base, out, "--h1", "New", "--inline", "--variants", os.path.join(root, "shots"), "nv", "V",
             "--audio", os.path.join(root, "sfx"), "snd", "Sounds", "--audio-images", os.path.join(root, "waves")])
    page = read(out)
    assert "/f/" not in page, "--inline still linked"
    assert "data:image/svg+xml;base64," in page, "SVG not inlined with its own MIME type"
    assert 'src="audio/snd/A_x.ogg"' in page
    assert "audio/snd/A_x.ogg" in json.load(open(out + ".files.json", encoding="utf-8"))


def t_variants_still_inline(root):
    setup(root)
    cp.main(["add", os.path.join(root, "base.html"), os.path.join(root, "o.html"), "--h1", "x",
             "--variants", os.path.join(root, "shots"), "q", "Q"])  # leaves LINK_MODE on in the module...
    out = os.path.join(root, "v.html")
    cp.main(["variants", os.path.join(root, "shots"), out])  # ...main() resets it
    page = read(out)
    assert "data:image/png;base64," in page and "/f/" not in page, "variants page did not inline"
    cp.LINK_MODE = False
    cp.cmd_variants(os.path.join(root, "shots"), out, "Direct")  # model_shots.py's call
    assert "data:image/png;base64," in read(out)


def t_add_upgrades_old_vote_script(root):
    base = setup(root)
    old = read(base).replace(cp.SCRIPT, cp.VOTE_JS_OLD)
    assert cp.VOTE_JS_OLD in old and "localDb" not in old
    open(base, "w", encoding="utf-8").write(old)
    out = os.path.join(root, "out.html")
    cp.main(["add", base, out, "--h1", "New", "--variants", os.path.join(root, "shots"), "nv", "V"])
    page = read(out)
    assert cp.VOTE_JS_OLD not in page, "old vote script kept"
    assert page.count(cp.SCRIPT) == 1, "new vote script not swapped in once"
    assert "no live updates across tabs" in page


def t_duplicate_ids_refused(root):
    base = setup(root)
    out = os.path.join(root, "out.html")
    try:
        cp.main(["add", base, out, "--h1", "New", "--variants", os.path.join(root, "shots"), "a", "dup"])
    except SystemExit as e:
        assert "duplicate vote ids" in str(e.code), e.code
    else:
        raise AssertionError("duplicate ids were not refused")
    assert not os.path.exists(out), "a page was written despite duplicate ids"


def t_relink_audio(root):
    base = setup(root)
    page = read(base).replace("</h1>", '</h1><audio src="audio/old/A_x.ogg"></audio><audio src="audio/old/gone.ogg"></audio>', 1)
    open(base, "w", encoding="utf-8").write(page)
    files = os.path.join(root, "base.html.files.json")
    json.dump({"audio/old/A_x.ogg": "sfx/A_x.ogg"}, open(files, "w", encoding="utf-8"), indent=1)
    out = os.path.join(root, "out.html")
    with contextlib.redirect_stdout(io.StringIO()) as log:
        cp.main(["add", base, out, "--h1", "New", "--relink-audio", files,
                 "--variants", os.path.join(root, "shots"), "nv", "V"])
    page = read(out)
    assert 'src="/f/sfx/A_x.ogg"' in page and 'src="audio/old/A_x.ogg"' not in page, "audio src not relinked"
    assert 'src="audio/old/gone.ogg"' in page and "gone.ogg" in log.getvalue(), "unmapped src not kept and reported"


def t_text_card_without_shot(root):
    base = setup(root)
    card = cp.vote_card("taste-1-b", "B: bigger frames", None, ["bigger frames"], pill=("taste pick", True),
                        meta={"question": "taste-1", "option": "B"})
    assert "<figure" not in card and "<img" not in card, "a text-only card still has a figure"
    assert 'data-id="taste-1-b"' in card and "taste pick" in card and "bigger frames" in card
    assert "&quot;file&quot;" not in card, "a text-only card names a file in its meta"
    out = os.path.join(root, "out.html")
    cp.cmd_add(base, out, [{"eyebrow": "Taste pick", "h2": "Frames?", "text": "x", "cards": [card]}], "New", "")
    assert 'data-id="taste-1-b"' in read(out)


TESTS = [t_add_writes_f_srcs, t_add_inline_flag, t_variants_still_inline, t_add_upgrades_old_vote_script,
         t_duplicate_ids_refused, t_relink_audio, t_text_card_without_shot]


class ComparePage(unittest.TestCase):
    """py_tests.py loads unittest cases only: one case per t_ function, each in its own temp dir."""


def _case(t):
    def run(self):
        root0 = cp.ROOT
        with tempfile.TemporaryDirectory() as d:
            try:
                t(d)
            finally:
                cp.ROOT, cp.LINK_MODE = root0, False
                cp.AUDIO_FILES.clear()
    return run


for _t in TESTS:
    setattr(ComparePage, "test_" + _t.__name__[2:], _case(_t))


def main():
    root0, failed = cp.ROOT, 0
    for t in TESTS:
        with tempfile.TemporaryDirectory() as d:
            try:
                t(d)
                print(f"ok   {t.__name__}")
            except BaseException:  # SystemExit too: a refusal where none is expected is a failure
                failed += 1
                print(f"FAIL {t.__name__}\n" + traceback.format_exc())
            finally:
                cp.ROOT = root0
    print(f"{len(TESTS) - failed}/{len(TESTS)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
