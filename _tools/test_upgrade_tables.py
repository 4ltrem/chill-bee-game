"""Tests for upgrade_tables.py on a fixture tree. Run: python -I _tools/test_upgrade_tables.py"""
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import upgrade_tables as u

ECON = 'const UPGRADE_IDS: Array[String] = ["a", "b", "c", "d"]   # note\n'
SHOP = '''const TAB_IDS: Array[String] = ["one", "two"]
const TAB_OF: Dictionary = {
	"a": "one", "b": "one",
	"c": "two",
}
'''
TEST = '''const ONE = ["a", "b"]
const MULTI = [
	"a",
	"b", "c",
]
var inline = {"a": 1, "b": 2, "d": 3}
# var commented = ["a", "b", "c"]
'''
CSV = "keys,en,fr\nquick_note_a,+1,+1 %\nquick_note_b,Longer note,Note plus longue\nother,xxxxxxxxxxxxxxxxxxxx,y\n"


def tree(root: Path) -> None:
    for rel, body in {"game/scripts/economy.gd": ECON, "game/scripts/shop_ui.gd": SHOP,
                      "game/tests/test_x.gd": TEST, "game/translations/journal.csv": CSV}.items():
        p = root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(body, encoding="utf-8")


def main() -> int:
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        tree(root)
        ids = u.upgrade_ids(root)
        assert ids == ["a", "b", "c", "d"], ids
        hits = u.id_tables(root, ids)
        assert hits == [("test_x.gd", 2, 3), ("test_x.gd", 6, 3)], hits   # 2-id list and the comment are skipped
        assert u.tab_rows(root) == {"one": 2, "two": 1}, u.tab_rows(root)
        n = u.longest_notes(root)
        assert n["en"] == (11, "quick_note_b") and n["fr"][1] == "quick_note_b", n
        text = "\n".join(u.report(root))
        assert "test_x.gd:2" in text and "one: 2/5" in text and "EN: 11" in text, text
        (root / "game/tests/test_x.gd").write_text("var z = 1\n", encoding="utf-8")
        assert "  none" in "\n".join(u.report(root))
    assert u.report(u.ROOT)   # the real tree runs
    print("test_upgrade_tables: all passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
