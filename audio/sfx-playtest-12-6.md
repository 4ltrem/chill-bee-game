---
author: andrew
type: audio
status: draft
description: Replacement candidates for bucket_land (soft wet squelch plop) and panel_open / panel_close (soft short sheet slide), all CC0, for the Design Votes page
---
# Sound effects: play-test 12/6 (sfx-playtest-12-6)
**Sources:** `GDD.md` (Aesthetic & Tone: "Tone & Audio"; §8 Accessibility: sound toggles; §9 UI & Screens), `_meta/drafts/0.3.5/playtest-notes.md` rows 10 and 11 (designer, 2026-12-06)
**Request:** Designer's play-test rows 10 and 11. Row 10: `bucket_land` (scraped comb cells landing in the centrifuge) should be "more like a squelch, thumpy noise": soft, wet, waxy plop with a low thump, under 0.4 s, not grating because it plays often. Row 11: `panel_open` / `panel_close` (Shop, Tools and Settings sheets) should be cozy, soft and short, under 0.3 s; open and close read as a pair.

**Licence summary:** every candidate is CC0 (no attribution required, commercial use allowed). Each licence was read on its OpenGameArt page in this run (the page's "License(s): CC0" line). Trimmed files were cut with ffmpeg (a fade-out on the cut end); the untrimmed originals are kept in each `originals/` folder. Nothing was listened to: each row is chosen by its length, file name and the page's description. The designer picks on the Design Votes page.

**Downloaded candidates:** `game/assets/audio/sfx/candidates-12-6/` (not in the sound table; `game/game_config.gd` is unchanged). Lengths are measured with ffprobe.

---

## bucket_land (row 10: soft wet squelch, low thump, under 0.4 s)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| | `bucket_land/A_oga-mud-10.ogg` (mud_10 from "25 CC0 mud sfx") | https://opengameart.org/content/25-cc0-mud-sfx | rubberduck | CC0 (https://creativecommons.org/publicdomain/zero/1.0/; OGA "License(s): CC0") | 0.27 s, OGG, 12.5 KB | A short mud squelch: wet and soft, the closest to a wet plop in the pack. |
| | `bucket_land/B_oga-slime-12.ogg` (slime_12 from "40 CC0 water / splash / slime SFX") | https://opengameart.org/content/40-cc0-water-splash-slime-sfx | rubberduck | CC0 (OGA "License(s): CC0"; the page tag reads "SFX - ok for commercial use") | 0.23 s, OGG, 13.6 KB | A slime squelch, the shortest of the slime set: a wet, waxy-sounding plop. Less thump than A, so it may need the bass lifted in Godot. |
| | `bucket_land/C_oga-mud-22.ogg` (mud_22, same pack) | https://opengameart.org/content/25-cc0-mud-sfx | rubberduck | CC0 (as above) | 0.33 s, OGG, 18.9 KB | A longer mud squelch with a little more body, just under the 0.4 s limit. The most "thumpy" of the three, but nearest the limit. |

*Not picked:* Freesound 207142 "MudSquelch.wav" (ahill86, CC0, https://freesound.org/s/207142/) is the right kind of sound, but its preview is 13.2 s, so it would need a cut to the squelch first. Freesound 683100 (bubbles bursting, CC0) is too bubbly. Freesound 167073 and 758646 are Attribution 4.0 (not picked).

## panel_open (row 11: soft, short, under 0.3 s; pairs with panel_close)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| | `panel_open/A_oga-menu-slide-05.wav` (5 Menu Screen Slide SFX 05) | https://opengameart.org/content/sfx-5-menu-screen-slides | CleytonKauffman | CC0 (OGA "License(s): CC0") | 0.27 s, WAV, 48 KB | A menu slide tagged slide, menu, screen. The same file is the pair for `panel_close/A`. |
| | `panel_open/B_oga-menu-slide-03.wav` (5 Menu Screen Slide SFX 03) | https://opengameart.org/content/sfx-5-menu-screen-slides | CleytonKauffman | CC0 (as above) | 0.19 s, WAV, 34 KB | The shortest soft slide of the set that still reads as a sheet moving: a quicker open. |
| | `panel_open/C_luckius-paper-sound-1-trim.wav` (from "Various Paper Sound Effects", paper_sound_-_1.mp3) | https://opengameart.org/content/various-paper-sound-effects | Luckius | CC0 (OGA "License(s): CC0"; the page says credit is "appreciated but not mandatory") | 0.30 s (cut from 0.49 s, fade over the last 0.1 s), WAV; original in `panel_open/originals/paper_sound_1.mp3` | A soft paper sound: the paper family the designer asked for. Cut to 0.3 s, so the tail may be abrupt in places. |

## panel_close (row 11: the pair of panel_open)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| | `panel_close/A_oga-menu-slide-05-reversed.wav` (panel_open A, played backwards) | https://opengameart.org/content/sfx-5-menu-screen-slides | CleytonKauffman (reversed by Andrew) | CC0 (as above; a reversed copy is still CC0) | 0.27 s, WAV, 48 KB | Exact mirror of panel_open A, so open and close read as one gesture. Reversing a slide can sound like a "suck in", so listen before picking. |
| | `panel_close/B_oga-menu-slide-02.wav` (5 Menu Screen Slide SFX 02) | https://opengameart.org/content/sfx-5-menu-screen-slides | CleytonKauffman | CC0 (as above) | 0.09 s, WAV, 17 KB | A very short tick of a close: the quickest option, may be too thin on its own. |
| | `panel_close/C_oga-book-flip-8-trim.wav` (book_flip.8, from "10 Book Page Flips") | https://opengameart.org/content/10-book-page-flips | StarNinjas | CC0 (OGA "License(s): CC0") | 0.28 s (cut from 0.60 s, fade over the last 0.09 s), WAV; original in `panel_close/originals/book_flip.8.ogg` | A page-turn: paper and cozy, with a soft close at the end. The cut may cut the page's last rustle. |

*Not picked:* Freesound and Kenney UI sounds (click, open, close) in `audio/sfx-harvest-loop.md` (Kenney `open_001` and `close_001` are the same file size and may be identical; the designer already disliked them). No CC0 wooden drawer slide was found on OpenGameArt (its drawer pack, node 143670, returned 403 on fetch).

---

## Designer picks (12/6, "use the maybes")
- `bucket_land`: candidate B (oga-slime-12) copied to `game/assets/audio/sfx/bucket_land.ogg`; the sounds table points to it (old .wav left in place).
- `panel_open`: candidate C (luckius-paper-sound-1-trim) overwrote `panel_open.wav`.
- `panel_close`: candidate C (oga-book-flip-8-trim) overwrote `panel_close.wav`.

## Licence flags for Connie
- **CC0, no attribution required, commercial use allowed:** every candidate in this shortlist (OpenGameArt pages read: rubberduck "25 CC0 mud sfx" and "40 CC0 water / splash / slime SFX"; CleytonKauffman "SFX - 5 Menu Screen Slides"; Luckius "Various Paper Sound Effects"; StarNinjas "10 Book Page Flips").
- **Courtesy credit only:** Luckius's page says credit "would be great but not mandatory". Not required; a credit line is optional.
- **Edited copies:** `panel_close/A` (reversed) and the three trimmed files are derived from CC0 sources. A derivative of a CC0 file stays CC0.
- **Not checked for licence on the sound page:** the Freesound MudSquelch 207142 is CC0 on its page, but it is not in the candidates, so it needs no action unless picked.
