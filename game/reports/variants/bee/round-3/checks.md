# style_check.py on the bee-r3 variants

## bee-r3-a: PASS

No rows.

## bee-r3-b: PASS

No rows.

## bee-r3-c: FAIL

| # | Rule | Where | Finding | Fix |
|---|---|---|---|---|
| 1 | V6 | `scenes/variants/bee-r3/bee-r3-c.tscn:46` | `Mesh_Mouth` is 0.04 units thin (< 0.05) and is not a rim or handle | make its thinnest dimension 0.05 units |
