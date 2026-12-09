"""Build one living "Design Votes" page: options to compare (images, audio, text), each voted yes / maybe / no with a note.

    python -I _tools/compare_page.py add PAGE OUT --h1 H1 [--brief TEXT] [--title T] [--inline]
        [--images DIR PREFIX TITLE [--image-notes NOTES.json]] ...      # one card per .png/.jpg/.webp/.gif/.svg in DIR
        [--audio DIR PREFIX TITLE [--audio-notes NOTES.json] [--audio-images SVG_DIR]] ...   # one player card per sound
        [--text OPTIONS.json PREFIX TITLE] ...                            # one card per text option
        [--stop BLACKBOARD ROW --option A=DIR ... --ref DIR --shot NAME --prefix P] ...   # a stop row of a run board

`add` puts the new questions at the top of PAGE (a new page is started from compare_page_head.html when PAGE does not
exist) and collapses everything already there under "Earlier questions"; OUT may be PAGE itself. Each section holds at
most 9 options, shown three to a row. Vote ids are cleaned to characters the vote store accepts and a duplicate id is
refused, since a shared id would make one card's buttons toggle another's (04-learnings G1).

NOTES.json: {"file name": "one line shown on that card"}. OPTIONS.json: a list of {"id", "title", "text"} (or of plain
strings). A `--stop` reads the latest "## Waiting for the owner" table of a run board (`| # | Rule | Where | Finding |
Fix |`, Fix = "A: ...; B: ...") and shows one card per option (its image NAME from each --option folder) plus the
current state from --ref.

Images link as `/f/<path relative to the repo root>` for votes_server.py, the local server that stores each vote as a
JSON file (page opened any other way cannot save: it says so, and "Copy votes" puts them on the clipboard). With
`--inline` images are embedded as data URIs so the page is one file. Audio is always linked, never embedded.
The page keeps its text and colours in compare_page_head.html. Standard library only.
Tests: python -I _tools/test_loops.py
"""
import argparse, base64, html, json, os, re, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # -I leaves the script's folder off sys.path
import project  # noqa: E402

ROOT = str(project.ROOT)  # the repo root; votes_server.py serves its files at /f/<repo-relative path>
LINK_MODE = True          # images link to /f/...; --inline embeds them
MAX_OPTIONS = 9
IMAGE_TYPES = {".png": "image/png", ".svg": "image/svg+xml", ".jpg": "image/jpeg", ".jpeg": "image/jpeg",
               ".webp": "image/webp", ".gif": "image/gif"}
AUDIO_TYPES = {".ogg": "audio/ogg", ".wav": "audio/wav", ".mp3": "audio/mpeg"}
VOTES = ("yes", "maybe", "no")


def b64(p):
    mime = IMAGE_TYPES.get(os.path.splitext(p)[1].lower(), "application/octet-stream")
    with open(p, "rb") as fh:
        return f"data:{mime};base64," + base64.b64encode(fh.read()).decode()


def link(path):
    """/f/<path relative to the repo root>, the local votes server's file route."""
    try:
        rel = os.path.relpath(os.path.abspath(path), ROOT)
    except ValueError:  # another drive on Windows
        rel = ".."
    if rel.startswith("..") or os.path.isabs(rel):
        sys.exit(f"{path} is outside the repo ({ROOT}); the local votes page can only link repo files")
    return "/f/" + rel.replace("\\", "/")


def shot_src(path):
    """An <img> src: the /f/ link, or the data URI with --inline."""
    return link(path) if LINK_MODE else b64(path)


def esc(s):
    return html.escape(s, quote=True)


def clean_id(sid):
    return re.sub(r"[^A-Za-z0-9_\-.~:@+]+", "-", sid).strip("-")  # the vote store refuses other characters


def vote_controls(sid):
    return (f'<div class="votes" role="group" aria-label="Vote for {esc(sid)}">'
            + "".join(f'<button type="button" data-v="{v}" aria-pressed="false">{v}</button>' for v in VOTES)
            + f'</div><textarea aria-label="Note for {esc(sid)}" placeholder="Note (optional)" rows="1"></textarea>')


def card(sid, title, media, lines=(), pill=None, meta=None):
    """One votable card (yes / maybe / no + note), the markup the page script binds to. media: html shown under the title."""
    sid = clean_id(sid)
    pill_html = f'<span class="pill {"ok" if pill[1] else "low"}">{esc(pill[0])}</span>' if pill else ""
    body = "".join(f'<p class="small">{l}</p>' for l in lines)
    return (f'<article class="card" data-id="{esc(sid)}" data-meta="{html.escape(json.dumps(meta or {}), quote=True)}">'
            f'<header><h2>{esc(title)}</h2>{pill_html}</header>{media}{body}{vote_controls(sid)}</article>')


def vote_card(sid, title, shot, lines=(), pill=None, meta=None, wide=False):
    """An image card. wide: keep the image's own proportions (a contact sheet) instead of the default box."""
    meta = dict(meta or {}, file=os.path.basename(shot))
    ratio = ' style="aspect-ratio:auto"' if wide else ""
    return card(sid, title, f'<figure><img src="{shot_src(shot)}" alt="{esc(title)}"{ratio}></figure>', lines, pill, meta)


def audio_card(sid, title, path, lines=(), meta=None, image=None):
    """A card with an audio player in place of the image; image: a waveform or cover shown above the player."""
    meta = dict(meta or {}, file=os.path.basename(path))
    fig = ""
    if image and os.path.isfile(image):
        fig = (f'<figure><img style="aspect-ratio:auto;height:auto;pointer-events:none" src="{shot_src(image)}" '
               f'alt="picture of {esc(title)}"></figure>')
    media = f'{fig}<audio controls preload="none" src="{link(path)}" style="width:100%"></audio>'
    return card(sid, title, media, lines, None, meta)


def text_card(sid, title, text, meta=None):
    return card(sid, title, f'<pre class="text">{esc(text)}</pre>', (), None, meta)


def load_json(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def png_size(path):
    """(width, height) of a PNG from its header, else None."""
    try:
        with open(path, "rb") as fh:
            head = fh.read(24)
        return struct.unpack(">II", head[16:24]) if head[:8] == b"\x89PNG\r\n\x1a\n" and len(head) >= 24 else None
    except OSError:
        return None


# ---------------------------------------------------------------------------------------------- sections
def image_section(folder, prefix, title, notes=None):
    files = sorted(f for f in os.listdir(folder) if os.path.splitext(f)[1].lower() in IMAGE_TYPES)[:MAX_OPTIONS]
    if not files:
        sys.exit(f"--images {folder}: no image files")
    notes = load_json(notes) if notes else {}
    cards, wide = [], False
    for f in files:
        stem = os.path.splitext(f)[0]
        sid = stem if stem.startswith(prefix) else f"{prefix}-{stem}"
        size = png_size(os.path.join(folder, f))
        wide = wide or bool(size and size[0] > size[1])  # a landscape image keeps its proportions, one card per row
        cards.append(vote_card(sid, stem, os.path.join(folder, f), [esc(notes[f])] if f in notes else [],
                               meta={"question": prefix}, wide=bool(size and size[0] > size[1])))
    return {"eyebrow": "Images", "h2": title, "wide": wide, "text": "Vote on each option, and say why in the note.",
            "cards": cards}


def audio_section(folder, prefix, title, notes=None, images=None):
    """One card per sound file in folder, at most 9. notes: JSON {file: line} (source, licence, why).
    images: a folder of pictures named <stem>.svg (or .png), one shown above each player."""
    files = sorted(f for f in os.listdir(folder) if os.path.splitext(f)[1].lower() in AUDIO_TYPES)[:MAX_OPTIONS]
    if not files:
        sys.exit(f"--audio {folder}: no .ogg, .wav or .mp3 files")
    notes = load_json(notes) if notes else {}
    cards = []
    for f in files:
        stem = os.path.splitext(f)[0]
        pic = next((os.path.join(images, stem + e) for e in (".svg", ".png") if images and os.path.isfile(os.path.join(images, stem + e))), None)
        cards.append(audio_card(f"{prefix}-{stem}", stem, os.path.join(folder, f), [esc(notes[f])] if f in notes else [],
                                meta={"question": prefix}, image=pic))
    return {"eyebrow": "Audio", "h2": title,
            "text": "Play each one, then vote yes on the one to use (or no on all of them, with a note).", "cards": cards}


def text_section(options_json, prefix, title):
    data = load_json(options_json)
    cards = []
    for i, o in enumerate(data[:MAX_OPTIONS], 1):
        o = {"id": str(i), "title": f"Option {i}", "text": o} if isinstance(o, str) else o
        cards.append(text_card(f"{prefix}-{o.get('id', i)}", o.get("title", f"Option {i}"), o.get("text", ""),
                               meta={"question": prefix}))
    if not cards:
        sys.exit(f"--text {options_json}: no options")
    return {"eyebrow": "Text", "h2": title, "text": "Read each option, then vote.", "cards": cards}


def waiting_row(blackboard, n):
    """Cells of row n of the latest '## Waiting for the owner' table: [#, Rule, Where, Finding, Fix]."""
    with open(blackboard, encoding="utf-8") as fh:
        text = fh.read()
    starts = [m.start() for m in re.finditer(r"^## Waiting for the owner", text, re.M)]
    if not starts:
        sys.exit("no '## Waiting for the owner' section in " + blackboard)
    for line in text[starts[-1]:].splitlines()[1:]:
        if line.startswith("## "):
            break
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if line.startswith("|") and len(cells) >= 5 and cells[0] == str(n):
            return cells
    sys.exit(f"row {n} not found in the latest 'Waiting for the owner' table")


def fix_options(fix):
    """'A: x; B: y' -> {'A': 'x', 'B': 'y'}."""
    parts = re.split(r"(?:^|;\s*)([A-Z]):\s*", fix.strip())
    return {parts[k]: parts[k + 1].strip().rstrip(";").strip() for k in range(1, len(parts) - 1, 2)}


def short(text, n=60):
    """An option's card title: its first clause, cut at a word boundary."""
    t = re.split(r"\s\(|;|\. ", text.replace("`", ""))[0].strip()
    return t if len(t) <= n else t[:n].rsplit(" ", 1)[0] + "…"


def stop_section(blackboard, row, options, ref, shot, prefix):
    """A stop row of a run board as a votable section: one card per option and the current state."""
    num, rule, where, finding, fix = waiting_row(blackboard, row)[:5]
    texts = fix_options(fix)
    cards = []
    for spec in options:
        letter, folder = spec.split("=", 1)
        cards.append(vote_card(f"{prefix}-{letter.lower()}", f"{letter}: {short(texts.get(letter, 'Option ' + letter))}",
                               os.path.join(folder, shot), [esc(texts.get(letter, ""))],
                               meta={"question": prefix, "option": letter}))
    cards.append(vote_card(f"{prefix}-ref", "Current state (reference)", os.path.join(ref, shot),
                           ["As it is now; nothing changes until you pick."], meta={"question": prefix, "option": "ref"}))
    return {"eyebrow": f"Stop &middot; {esc(rule)}", "h2": f"{rule}: {finding}",
            "text": f"<code>{esc(where)}</code>. Vote yes on the option to apply.", "cards": cards}


# ---------------------------------------------------------------------------------------------- the page
SCRIPT = r"""<script>
(function(){
  const status = document.getElementById('status');
  const cards = [...document.querySelectorAll('.card[data-id]')];
  const state = {};
  function paint(id){
    const c = cards.find(x => x.dataset.id === id); if (!c) return;
    const s = state[id] || {};
    c.querySelectorAll('.votes button').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.v === s.vote)));
    const t = c.querySelector('textarea'); if (document.activeElement !== t) t.value = s.note || '';
  }
  function tally(){
    const n = {yes:0, maybe:0, no:0}; cards.forEach(c => { const s = state[c.dataset.id]; if (s && n[s.vote] !== undefined) n[s.vote]++; });
    return `${n.yes} yes · ${n.maybe} maybe · ${n.no} no · ${cards.length - n.yes - n.maybe - n.no} not voted`;
  }
  // lightbox: a wide image (a contact sheet) opens at its own size and scrolls; a tall one fits the window
  const lb = document.getElementById('lb');
  document.querySelectorAll('.card figure img').forEach(img => img.addEventListener('click', () => {
    lb.querySelector('img').src = img.src; lb.classList.toggle('full', img.naturalWidth / img.naturalHeight > 0.6);
    lb.classList.add('open'); lb.scrollTo(0, 0); }));
  lb.addEventListener('click', () => lb.classList.remove('open'));
  document.addEventListener('keydown', e => { if (e.key === 'Escape') lb.classList.remove('open'); });

  // votes are stored by votes_server.py (/api/votes); any other way of opening the page cannot save
  const local = ['localhost', '127.0.0.1'].includes(location.hostname);
  async function save(id){
    if (!local) return;
    const c = cards.find(x => x.dataset.id === id);
    const s = state[id] || {};
    const doc = Object.assign({}, JSON.parse(c.dataset.meta), {vote: s.vote || null, note: s.note || '', updatedAt: new Date().toISOString()});
    try {
      const r = await fetch('/api/votes/' + encodeURIComponent(id), {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(doc)});
      if (!r.ok) throw new Error('HTTP ' + r.status);
      status.textContent = 'Saved · ' + tally();
    } catch (e) { status.textContent = 'Could not save (' + e.message + '). Your vote shows here but is not stored.'; }
  }
  cards.forEach(c => {
    const id = c.dataset.id;
    c.querySelectorAll('.votes button').forEach(b => b.addEventListener('click', () => {
      state[id] = Object.assign({}, state[id], {vote: (state[id] && state[id].vote === b.dataset.v) ? null : b.dataset.v});
      paint(id); save(id);
    }));
    const t = c.querySelector('textarea'); let deb;
    t.addEventListener('input', () => { state[id] = Object.assign({}, state[id], {note: t.value}); clearTimeout(deb); deb = setTimeout(() => save(id), 800); });
  });
  if (status) {
    const tools = document.createElement('p'); tools.className = 'tools';
    const copy = document.createElement('button'); copy.type = 'button'; copy.textContent = 'Copy votes';
    copy.addEventListener('click', () => navigator.clipboard && navigator.clipboard.writeText(JSON.stringify(state, null, 1)));
    tools.appendChild(copy); status.after(tools);
  }
  if (!local) { if (status) status.textContent = 'Votes cannot be saved here: open the page through votes_server.py (http://127.0.0.1:8765/), or use Copy votes.'; return; }
  fetch('/api/votes').then(r => { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); }).then(m => {
    Object.entries(m || {}).forEach(([id, v]) => { state[id] = {vote: v.vote || null, note: v.note || ''}; paint(id); });
    if (status) status.textContent = tally() + ' · loaded once from the local server (no live updates across tabs)';
  }).catch(e => { if (status) status.textContent = 'Could not load saved votes (' + e.message + ').'; });
})();
</script>"""

LIGHTBOX = '<div class="lb" id="lb" role="dialog" aria-label="Full-size image"><img alt=""></div>'


def new_page(title="Design Votes"):
    """An empty page from the head file: the wrap, the lightbox and the vote script."""
    with open(os.path.join(HERE, "compare_page_head.html"), encoding="utf-8") as fh:
        head = fh.read()
    head = re.sub(r"<title>[^<]*</title>", f"<title>{esc(title)}</title>", head, count=1)
    return head + '<div class="wrap">\n</div>\n' + LIGHTBOX + "\n" + SCRIPT + "\n</body></html>\n"


def add_sections(page, sections, h1, brief, title=None):
    """Put new question sections at the top of the page; everything already there is collapsed under "Earlier
    questions". sections: [{eyebrow, h2, text, cards: [card html], wide?}]."""
    i = page.index('<div class="wrap">') + len('<div class="wrap">')
    k = page.rindex("</div>", 0, page.rindex('<div class="lb"'))
    old = page[i:k].replace(' id="status"', "").strip()
    eyebrow = project.get("votes.eyebrow", "Comparisons")
    new = [f'\n<section class="brief"><span class="eyebrow">{esc(eyebrow)}</span>',
           f"<h1>{esc(h1)}</h1><p>{brief}</p>", '<p class="status" id="status">Loading saved votes…</p></section>']
    for sec in sections:
        grid = '<div class="rgrid" style="grid-template-columns:minmax(0,1fr)">' if sec.get("wide") else '<div class="rgrid">'
        new.append(f'<section class="row"><span class="eyebrow">{sec["eyebrow"]}</span><h2>{esc(sec["h2"])}</h2>'
                   f'<p class="small">{sec["text"]}</p>{grid}' + "\n".join(sec["cards"]) + "</div></section>")
    if old:
        new.append(f'<details><summary>Earlier questions</summary><div class="wrap">{old}</div></details>\n')
    page = page[:i] + "\n".join(new) + "\n" + page[k:]
    if title:
        page = re.sub(r"<title>[^<]*</title>", f"<title>{esc(title)}</title>", page, count=1)
    return page


def cmd_add(page_path, out, sections, h1, brief, title=None):
    if os.path.isfile(page_path):
        with open(page_path, encoding="utf-8") as fh:
            page = fh.read()
    else:
        page = new_page(title or h1)
    new = add_sections(page, sections, h1, brief, title)
    ids = re.findall(r'data-id="([^"]+)"', new)
    dups = sorted({i for i in ids if ids.count(i) > 1})
    if dups:  # a shared id makes one card's buttons toggle another's
        sys.exit("duplicate vote ids, nothing written: " + ", ".join(dups))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(new)


class StopAction(argparse.Action):
    """--stop BLACKBOARD ROW opens a group; the --option/--ref/--shot/--prefix after it fill that group."""
    def __call__(self, parser, ns, values, option_string=None):
        stops = list(getattr(ns, self.dest) or [])
        stops.append({"bb": values[0], "row": values[1], "option": [], "ref": None, "shot": None, "prefix": None})
        setattr(ns, self.dest, stops)


class StopPart(argparse.Action):
    def __call__(self, parser, ns, values, option_string=None):
        stops = getattr(ns, "stops", None)
        if not stops:
            parser.error(f"{option_string} must come after a --stop")
        key = self.dest
        if key == "option":
            stops[-1]["option"].append(values)
        elif stops[-1][key] is not None:
            parser.error(f"{option_string} given twice for --stop {stops[-1]['row']}")
        else:
            stops[-1][key] = values


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("add", help="put new questions at the top of a page (started if it does not exist)")
    s.add_argument("page")
    s.add_argument("out")
    s.add_argument("--h1", required=True)
    s.add_argument("--brief", default="")
    s.add_argument("--title")
    s.add_argument("--images", nargs=3, metavar=("DIR", "PREFIX", "TITLE"), action="append", default=[])
    s.add_argument("--image-notes", action="append", default=[], help="JSON {file: line} per --images, in order")
    s.add_argument("--audio", nargs=3, metavar=("DIR", "PREFIX", "TITLE"), action="append", default=[],
                   help="a sound vote: one player card per audio file in DIR")
    s.add_argument("--audio-notes", action="append", default=[], help="JSON {file: line} per --audio, in order")
    s.add_argument("--audio-images", action="append", default=[], help="picture folder (<stem>.svg or .png) per --audio, in order")
    s.add_argument("--text", nargs=3, metavar=("OPTIONS_JSON", "PREFIX", "TITLE"), action="append", default=[])
    s.add_argument("--stop", nargs=2, metavar=("BLACKBOARD", "ROW"), action=StopAction, dest="stops", default=[],
                   help="a stop row; the --option, --ref, --shot, --prefix after it belong to it")
    s.add_argument("--option", action=StopPart, metavar="LETTER=DIR")
    s.add_argument("--ref", action=StopPart)
    s.add_argument("--shot", action=StopPart)
    s.add_argument("--prefix", action=StopPart, help="vote id prefix of the --stop before it")
    s.add_argument("--inline", action="store_true", help="embed images as data URIs (one self-contained file)")
    a = ap.parse_args(argv)
    global LINK_MODE
    LINK_MODE = not a.inline  # set per run, so one call (or test) never leaks into the next
    for st in a.stops:
        if not (st["option"] and st["ref"] and st["shot"] and st["prefix"]):
            sys.exit(f"--stop {st['row']}: needs its own --option, --ref, --shot and --prefix after it")
    secs = [stop_section(st["bb"], int(st["row"]), st["option"], st["ref"], st["shot"], st["prefix"]) for st in a.stops]
    secs += [image_section(d, pre, t, a.image_notes[n] if n < len(a.image_notes) else None)
             for n, (d, pre, t) in enumerate(a.images)]
    secs += [audio_section(d, pre, t, a.audio_notes[n] if n < len(a.audio_notes) else None,
                           a.audio_images[n] if n < len(a.audio_images) else None) for n, (d, pre, t) in enumerate(a.audio)]
    secs += [text_section(j, pre, t) for j, pre, t in a.text]
    if not secs:
        sys.exit("nothing to add: give --images, --audio, --text or --stop")
    cmd_add(a.page, a.out, secs, a.h1, a.brief, a.title)


if __name__ == "__main__":
    main(sys.argv[1:])
