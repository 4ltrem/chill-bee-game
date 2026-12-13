# Node follow-structure audit (12/13)

Designer 12/13: "it should be infered moving anything move also the child items from it's hirarchy" then "identify any other instance or similar structure problems with nodes". Read-only Explore audit; the two "broken now" rows were checked by the lead (hive_comb_view.gd:81-83, auto_scraper.gd:30 vs `ScraperHead` in auto_scraper.tscn). Rule: [[move-with-children]].

| # | Where | Owner -> follower | Problem | Suggested fix |
|---|---|---|---|---|
| 1 | hive_comb_view.gd:56,81-83 | FrameBar(Deep)N -> resting cells FrameCellsN | **Broken now:** cells placed from SlotN (y 0.348); deep bars at 0.0347, so resting deep cells float above their bars | place from the bar (as honeycomb place()), or parent under the bar; drop duplicate Slot transforms |
| 1b | honeycomb.gd:93-96 | FrameBars group -> Honeycomb | copies the bar's local position; moving/scaling FrameBars leaves cells behind | use the bar's global_transform or reparent |
| 1c | hive.gd:281 | bar -> cell size | reads Slot1 scale | read the bar's scale |
| 2 | auto_scraper.gd:30-32,107-113 | scraped frame -> ScraperHead | **Broken now:** looks up "Head", node is "ScraperHead"; no HeadStart/HeadEnd; fixed ±head_span sweep; tines sized for a standard frame, rail height 1.33 assumes standard | fix the lookup; place/sweep from the scraped bar's transform and AABB |
| 3 | main.tscn:444, main.gd:801-806 | Hive -> ZoomFraming | fixed sibling marker; zoom_size / deep_frame_zoom_size assume frame size | parent under Hive or derive from bars AABB + rise |
| 4 | centrifuge.tscn:149, centrifuge.gd:252,655 | Bucket -> BucketMouth | root marker copying the bucket top | parent under Spinner/Bucket |
| 5 | centrifuge.gd:24 | bucket radius -> heap | HEAP_RADIUS 3.0 constant | derive from bucket AABB |
| 6 | centrifuge.tscn:80-84 | Bucket -> HoneyBottom/HoneyTop | siblings copying floor/rim | children of Bucket |
| 7 | centrifuge.tscn:126-132, centrifuge.gd:934,942 | Spigot -> SpigotJar, stream | hand-placed at the tip; Spigot Flow widens the spigot | SpigotTip marker under Spigot |
| 8 | centrifuge.tscn:146, centrifuge.gd:93,740 | bucket/lid -> LidLeanSpot | root marker + LEAN_OUT_PER_RAISE 0.45 | derive from bucket AABB |
| 9 | hive.tscn:76 | Hive walls -> HiveLidSpot | root marker assumes walls at ±0.63 | under HiveBody |
| 10 | truck.tscn:276, truck.gd:588 | StackL -> ExhaustStack | marker near pipe base; StackR no puff; puffs at level 0 with pipes hidden | marker at StackL top inside Stacks |
| 11 | truck.gd:400, truck.tscn:273 | Bed -> BedJars, CoinStack | BedJars sibling of Bed; coins = BedJars + fixed offset | BedJars child of Bed; coins from bed AABB |
| 12 | truck.tscn:279 | Cab/Level5 -> SellAnchor | fixed y 1.62 | derive from truck AABB |
| 13 | centrifuge.tscn:140 | Lid/gears -> CentrifugeAnchor | fixed y 3.77 | under Lid |
| 14 | jar_crate.tscn:15-22, truck.gd:443,458,467 | CrateBox -> CrateFulls/CrateJars/CrateEmpties/label | siblings; CrateJars duplicates CrateFulls; label y 1.4 | children of CrateBox; drop CrateJars |
| 15 | bees.gd:49,144 | Hive entrance -> bee home | hive origin + 0.5, read once at _ready | BeeEntrance marker under HiveBody |
| 16 | flower_patch.gd:9 | Base -> radius | AUTHORED_RADIUS 0.9 | derive from Base AABB |

Already fine: HeapRoot, Gears, truck wheels, fork footprint (tine meshes), _rack_box (AABB), PatchSlots and forage targets (groups); spigot_levels.tscn is preview only.
