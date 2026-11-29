---
id: L15
title: "L15 · Raw tabs in mutations.json crashed mutate.py"
description: "Raw tabs in the mutations file crashed `mutate.py`"
date: 2026-11-08
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: check
prevention: code
status: "Code: JSON validity test"
---

# L15 · 2026-11-08 · Raw tabs in mutations.json crashed mutate.py

- **What broke:** `mutate.py` died on `json.load` ("Invalid control character", line 853); then the item 21 mutation matched nothing (`find` occurs 0 times).
- **How noticed:** Rex's run of the items 19–21 mutations.
- **Cause:** Quinn wrote GDScript indentation as literal tab characters inside JSON strings; when they were escaped by hand, one got three tabs where `truck.gd` has two.
- **How fixed:** the strings use `\t`, matched to the file's real indentation.
- **Prevention:** `test_generate.test_mutations_file_is_valid_json_with_named_entries` parses the file and checks names are unique; a `find` that matches 0 times shows as BROKEN in `mutate.py`.
