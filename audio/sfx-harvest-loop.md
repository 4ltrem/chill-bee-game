---
author: andrew
type: audio
status: approved
decided: 2026-12-08
decision: done as the record of the picks and licences; voted in three rounds, the picks shipped in the 0.3.4 audio build (designer, /next draft review)
description: Soft, cozy sound effects for the harvest loop, the sale, purchases, UI taps, patch planting, the hint, victory and a meadow bed, all CC0
---
# Sound effects: harvest loop (sfx-harvest-loop)
**Sources:** `GDD.md` (Aesthetic & Tone: "Tone & Audio", "Motion & Particles"; §2 Phase 1 Uncapping, Stages 1–3; §8 Accessibility: sound toggles; §9 UI & Screens), `proposals/design/juice-pass.md` (ranked first cut and the moment table, items 1–12)
**Request:** Sound effects for Chill Bee Game (designer, 2026-11-30): 2–3 short, soft candidates per moment, free-licence first (CC0, then CC-BY). Music is out of scope: the backing track is the designer's own. Nothing has been placed in `game/`.

**Licence summary:** every pick is CC0 (no attribution required, commercial use and changes allowed). Each licence was read on its source page in this run (OpenGameArt and Kenney pages; the Kenney GitHub port's LICENSE.txt). Commercial stock sites were excluded (paid or restricted). Freesound was excluded from these first picks (no licence confirmed); in vote round 1 below, Freesound previews are used only where the sound page itself shows CC0.

**Downloaded picks:** `audio/sfx-harvest-loop/` (15 files; the designer's verdicts are in the first column below). Lengths for WAV files were read from the file header; OGG and MP3 lengths were not measured (no probe tool in the run), so they are given as file size.

---

## Wax cell uncap pop (juice item 1; GDD §2 Stage 1, "tactile popping")
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ | pop1.wav (from "pop sounds 0") | https://opengameart.org/content/pop-sounds-0 | EZduzziteh | CC0 (https://creativecommons.org/publicdomain/zero/1.0/; OGA "License(s): CC0") | about 0.06 s, WAV stereo 44.1 kHz; pack of 9 pops (pop1–pop9.wav) | Short, poppy and cute: the tactile pop the GDD asks for, without being harsh. Tagged "cute" on the page. |
| | pop2–pop9.wav (same pack) | https://opengameart.org/content/pop-sounds-0 | EZduzziteh | CC0 | WAV, 8–75 KB each | Alternates, so each scraped cell can use a different pop and repeats do not sound mechanical. |
| | 3 Pop Sounds | https://opengameart.org/content/3-pop-sounds | wubitog | CC0 (OGA "License(s): CC0") | WAV/OGG (size not measured) | Backup pop set from the "Bubble Pop" collection. |
| | pop! | https://opengameart.org/content/pop | 0f9ran | CC0 (OGA "License(s): CC0") | MP3, OGG (5 KB), WAV | Single soft pop in three formats; a fallback if the pop sets sound too bright. |

## Cell landing in the bucket (juice item 2; the honey splash)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ | drop_001.wav (Kenney Interface Sounds) | https://kenney.nl/assets/interface-sounds ; port: https://github.com/Calinou/kenney-interface-sounds | Kenney (www.kenney.nl) | CC0 (kenney.nl page "CC0 License"; repo LICENSE.txt "Creative Commons Zero, CC0") | 0.13 s, WAV mono/stereo 44.1 kHz (drop_001–004 available) | A soft, small drop that reads as a honey droplet landing in the glass bucket. |
| | coinsplash.ogg ("coin splash") | https://opengameart.org/content/coin-splash | LordTomorrow | CC0 (OGA "License(s): CC0") | OGG, 8 KB | A liquid-like splash; slightly more "coins" than "honey". Use only if the drop sounds too thin. |

## Centrifuge crank and spin (juice item 3; a loop that speeds up with the tap rate)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ | tickloop-amp.wav (from "clock wind sounds") | https://opengameart.org/content/clock-wind-sounds | BMacZero | CC0 (OGA "License(s): CC0") | 1.22 s, WAV mono 44.1 kHz, a loop of ticks | A ratchet-like tick loop reads as a hand crank. It can be played faster as the spin rises. Its loop point still needs a listen in Godot. |
| | generator loop | https://opengameart.org/content/generator-loop | YCbCr | CC0 (OGA "License(s): CC0") | MP3, 61 KB | A low motor hum for a spin that sits under the honey sound. A commenter says the original does not loop cleanly; a corrected file is linked in its comments. |
| | chain winch sounds | https://opengameart.org/content/chain-winch-sounds | bart | CC0 (OGA "License(s): CC0") | WAV/OGG (size not measured) | Metal clicks like a winch: a crank with more mechanical character. |
| | 30 CC0 SFX loops | https://opengameart.org/content/30-cc0-sfx-loops | rubberduck | CC0 (OGA "License(s): CC0") | Pack, 11 machine loops | A broader set of machine loops if the tick loop is too clicky. |

## Honey pour from the spigot (juice item 4; the pour stream)
No CC0 honey or liquid-pour sound was confirmed in this run. The Freesound honey and pour hits (for example a cold-cup pour and honey tea stirring) showed no licence on the search snippets, and were not used. **Gap:** a licence-confirmed pour needs a second pass (Freesound's CC0 filter, searched for "honey" or "pour").

## Jar lid pop and jar clink on landing (juice item 4)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ (lid) | pop_.ogg (from "pop") | https://opengameart.org/content/pop | 0f9ran | CC0 (OGA "License(s): CC0") | OGG, 5 KB (also MP3, WAV) | A short pop for the lid snapping on. Same family as the uncap pop, so the two moments match. |
| idk  (clink) | glass_001.wav (Kenney Interface Sounds) | https://kenney.nl/assets/interface-sounds | Kenney | CC0 (see above) | 0.29 s, WAV mono 44.1 kHz (glass_001–006 available) | A small glass tap for a full jar touching the truck bed or the crate. |
| | glass_002–006.wav (Kenney) | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | WAV | Alternates for jar landings, so consecutive jars do not repeat exactly. |
| | glass bottle (open & close) | https://opengameart.org/content/glass-bottle-open-and-close | sinny | Listed as CC0 in a search snippet; **not confirmed on the page** (the fetch did not show the licence line) | MP3, about 9 KB | Possible glass-lid sound. Not used until its licence line is checked. |

## Truck engine start and drive-off with a putter (juice: truck bob and exhaust puffs)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| no | generic_car_startengine.wav ("car engine start 01") | https://opengameart.org/content/car-engine-start-01 | looneybits | CC0 (OGA "License(s): CC0") | 1.65 s, WAV stereo 44.1 kHz | Engine start for the truck. **It is a car, not a truck,** so it stands in for the start only. |
| | generic_car_startengine_1.wav (same page) | https://opengameart.org/content/car-engine-start-01 | looneybits | CC0 | WAV, 178 KB | Alternate start take. |
| | Freesound truck and van recordings (sounds 92619, 500193, craigsmith truck pack) | https://freesound.org/s/92619 ; https://freesound.org/people/chlund/sounds/500193/ | various | **Not confirmed**: no licence on the search snippet | n/a | Truck-specific, so worth checking for CC0 on the page. Not used. |
| | No CC0 drive-off or putter found | n/a | n/a | n/a | n/a | **Gap:** a putter or drive-off needs a CC0 search or a designer recording. |

## Sale coins and cash (juice item 5; the coin flight)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| no, sounds like a single coin | coin_drop.ogg ("coin drop") | https://opengameart.org/content/coin-drop | Vinrax | CC0 (OGA "License(s): CC0") | OGG 26 KB (also FLAC, MP3, WAV) | A soft coin drop, the right scale for a small sale and several coins flying in. |
| | coin.wav ("plingy coin") | https://opengameart.org/content/plingy-coin | Fupi | CC0 (OGA "License(s): CC0") | WAV, 160 KB | Brighter coin pickup; use if the drop feels too quiet for the sale. |
| | 10 8bit coin sounds | https://opengameart.org/content/10-8bit-coin-sounds | Luke.RUSTLTD | CC0 (OGA "License(s): CC0") | 10 files | Retro coin set; more arcade than cozy. |

## Buying an upgrade (juice item 6)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| no, sounds flimsy | snd_purchase_0.wav ("purchasing sound effect") | https://opengameart.org/content/purchasing-sound-effect | Spring Spring | CC0 (OGA "License(s): CC0") | 1.62 s, WAV stereo 96 kHz | A purchase chime for buying an upgrade; the one purchase sound checked. |
| | confirmation_001.wav (Kenney) | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 001–004 in WAV | A quieter fallback if the purchase sound feels too busy. |

## UI tap and panel open and close (juice item 11; UI_DESIGN rule 11)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ (tap) | click_001.wav | https://kenney.nl/assets/interface-sounds | Kenney | CC0 (see above) | 0.12 s, WAV mono 44.1 kHz | A plain, soft tap for every button and icon. click_002–005 are alternates. |
| ✓ (open) | open_001.wav | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 0.15 s, WAV mono | Sheet open. **Note:** open_001 and close_001 are the same file size (13,134 bytes); they may be identical, so the designer should listen. |
| ✓ (close) | close_001.wav | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 0.15 s, WAV mono | Sheet close, the pair for open_001. Alternates: maximize_001 and minimize_001 (Kenney). |

## Patch planting (juice item 8; soft rustle or sparkle)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| no | pluck_001.wav (Kenney Interface Sounds) | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 0.11 s, WAV stereo 44.1 kHz (pluck_002 available) | A small plucked sparkle when a wildflower patch grows. |
| | 20 rustles of dry leaves | https://opengameart.org/content/20-rustles-dry-leaves | qubodup | CC0 (OGA "License(s): CC0") | 20 FLAC files | A soft rustle for the grow-in if a sparkle alone is not enough. |
| | magical_1–6.ogg ("magic spell sfx") | https://opengameart.org/content/magic-spell-sfx | JaggedStone | CC0 (OGA "License(s): CC0") | OGG, 37–79 KB each | Magic-sparkle options; more fantasy than meadow. |

## Hint bubble appear (the first-time hint, GDD §7)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| unsure | bong_001.wav (Kenney Interface Sounds) | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 0.13 s, WAV mono 44.1 kHz | A light "bong" that says something new appeared, without startling. |
| | pop! (0f9ran) or pop1.wav (EZduzziteh) | see the uncap pop table | various | CC0 | short | Alternates if the hint should match the uncap pop. |

## Victory jingle (juice item 9; the bumble bee visitor)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ | winfretless_0.ogg ("win jingle") | https://opengameart.org/content/win-jingle | Fupi | CC0 (OGA "License(s): CC0") | OGG, 37 KB (WAV also listed; about 1–2 s) | A short, warm win phrase. Length measured by size only. |
| | victory sting | https://opengameart.org/content/victory-sting | congusbongus | CC0 (OGA "License(s): CC0") | OGG, 133 KB | A chiptune sting; brighter and more 8-bit. |
| | Music Jingles (Kenney) | https://kenney.nl/assets/music-jingles | Kenney | CC0 (kenney.nl page "CC0 License") | 85 files; file names not checked | Kenney's short jingles may include a cozy victory phrase. Check the pack before use. |

## Ambient meadow bed (birds, light wind, loopable; bee hum not found)
| Pick | Title | URL | Author | Licence (URL) | Length / format | Why it fits |
|---|---|---|---|---|---|---|
| ✓ | Birds and Wind - Ambient (Birds and Wind - Ambient_1.ogg) | https://opengameart.org/content/birds-and-wind-ambient-birds-wind-and-synth | Spring Spring | CC0 (OGA "License(s): CC0") | OGG, 1.9 MB, length not measured | Birds and light wind with no music on the bed, which sits under the designer's track. A commenter calls it a loop; the loop point is unverified. |
| | park_ambience_birds.wav / park_ambience_wind.wav / park_ambience_river.wav | https://opengameart.org/content/park-ambiences | Thimras | CC0 (OGA "License(s): CC0") | WAV, 74–99 KB each | Separate bird and wind layers: a mix of two layers would let the level be set per moment. |
| | bird chirping sounds | https://opengameart.org/content/bird-chirping-sounds | syncopika | CC0 (OGA "License(s): CC0") | MP3 120 KB, WAV 528 KB | Bird-only layer for a meadow mix. |
| | **Gap:** bee humming | n/a | n/a | n/a | n/a | No CC0 bee hum found. |

---

## Licence flags for Connie
- **Kenney Interface Sounds** (click, open, close, drop, glass, bong, pluck, confirmation): CC0 on kenney.nl and in the Godot port's LICENSE.txt. No attribution required; a credit is optional. Commercial use allowed.
- **All other picks** (OpenGameArt): CC0 on each page. No attribution required. Several authors wrote "nothing to do, just use it" or "no credits needed" (for example "bubbles pop"); a credit line is courtesy only. The "glass bottle" candidate's licence is unconfirmed (corrected 2026-11-30); it is not a pick.
- **8-bit sound effect pack (OwlishMedia)**: listed as CC0, but its bundled License.txt says "except reselling them", and a commenter raised it. **Not picked.** Flag for Connie if the team wants a pack from it.
- **Cork (Blender Foundation / Yo Frankie, CC-BY 3.0)** and **wind loop (AntumDeluge, CC-BY 3.0)**: require attribution in the credits. **Not picked.** Listed here so no one picks them by mistake.
- **"dry bushes", "growth spell", "elemental spell"**: CC-BY-SA or CC-BY (attribution, share-alike for SA). **Not picked.**
- **Freesound** (truck, honey and cash results): no licence was confirmed for the first picks, so none are among them. Vote round 1 uses Freesound previews whose sound page shows CC0. Anything from Freesound needs its licence line read on the sound page before use.
- **Commercial stock sites** (Artlist, Motion Array, Soundstripe, AudioJungle, ElevenLabs): paid or AI-generated terms. **Not used.**
- **Unclear:** the glass bottle (sinny) licence and the Kenney Music Jingles file names are not confirmed. Also the truck start is a car, and the honey pour, drive-off and bee hum have no CC0 pick yet.
- **Loops to check in Godot:** tickloop-amp.wav (crank), Birds and Wind - Ambient (meadow). Neither loop point was tested.

---

## Vote round 1 candidates
The moments the designer did not pick (2026-11-30) go on the Design Votes page, one section per moment. Files are in `audio/sfx-harvest-loop/vote-r1/<moment>/`, named by letter, source and format. Kenney packs come from kenney.nl (each zip has a CC0 License.txt). Freesound originals need a login, so the Freesound files are the **lq OGG previews** (30 s at most); durations below are the originals'. Kenney and OGA OGG durations were not measured, so the size is given. Nothing was listened to; each "why" comes from the sound's name or description. The 1 MB cap was lifted for the two V8 recordings only.

**Designer's verdicts (votes read 2026-11-30, `game/reports/votes/sfx-r1/decisions.json`):**
- Picked: truck start **A** (diesel); jar clink **C** (impactGlass medium).
- Maybe: buy upgrade A (getting close); hint B (right track, too digital; keep for another action); patch B (right idea, too weak, needs louder); bee hum A (too loud; distance-based volume: loud near the hive, near-silent in farm view).
- All no: truck drive-off (A too loud, B muffled, C duplicate, D V8 loved but doesn't fit); sale coins (A an ending sound, B fake, C no); honey pour (stand-in rejected).
- Keep for later: patch C (magical_1, another action), hint B.
- Round 2: drive-off, sale coins, buy upgrade, hint, patch (louder rustle), honey pour, bee hum (optional). Rules: no file in two sections; no muffled or low-bitrate files (full-quality originals or skip); cozy, soft, not intense, no voices.

### jar clink
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `jar-clink/A_kenney-glass_001.wav` | https://kenney.nl/assets/interface-sounds | Kenney | CC0 (page; pack License.txt) | 0.29 s | The original candidate, a small glass tap. |
| B | `jar-clink/B_kenney-impactGlass_light_000.ogg` | https://kenney.nl/assets/impact-sounds | Kenney | CC0 (page; pack License.txt) | 6.5 KB | Light glass impact: a clink rather than a tap. |
| C | `jar-clink/C_kenney-impactGlass_medium_000.ogg` | https://kenney.nl/assets/impact-sounds | Kenney | CC0 | 8.4 KB | Slightly heavier glass, for a full jar. |

### truck start (small, cute truck or van)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `truck-start/A_freesound-500193-diesel-start.ogg` | https://freesound.org/people/chlund/sounds/500193/ | chlund | CC0 (sound page) | 0:18.1 | Diesel start, revs and stop: a truck-type start, not a car. |
| B | `truck-start/B_freesound-487161-large-truck-start.ogg` | https://freesound.org/people/craigsmith/sounds/487161/ | craigsmith | CC0 (sound page) | 1:36.9 | Large truck start and idle; **large, not small**, may be heavy. |
| C | `truck-start/C_freesound-534931-noisy-truck.ogg` | https://freesound.org/people/spurioustransients/sounds/534931 | spurioustransients | CC0 (sound page) | 0:19.4 | Tagged truck and van; engine start and stop. |
| D | `truck-start/D_freesound-213976-v8-start-idle.ogg` | https://freesound.org/s/213976 | Ears68 | CC0 (sound page); field recording, not a video rip | 2:20.3 | V8 start and rough idle (designer's request). Engine size not confirmed as small-block. **Louder than the cozy tone**; may need pitching up or softening. The burnout part is not wanted. |

### truck drive-off (putter as it pulls away)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `truck-drive-off/A_freesound-156828-small-tractor.ogg` | https://freesound.org/s/156828 | the_yura | CC0 (sound page) | 0:45.7 | A small tractor: the closest to a cute putter. |
| B | `truck-drive-off/B_freesound-487157-large-truck-gravel.ogg` | https://freesound.org/people/craigsmith/sounds/487157 | craigsmith | CC0 (sound page) | 1:01.1 | Large truck on gravel: a drive-away, but heavy. |
| C | `truck-drive-off/C_freesound-534931-noisy-truck.ogg` | https://freesound.org/people/spurioustransients/sounds/534931 | spurioustransients | CC0 (sound page) | 0:19.4 | Weak fit: start and stop, not a drive-away (same file as truck-start C). |
| D | `truck-drive-off/D_freesound-432508-v8-revs.ogg` | https://freesound.org/s/432508 | holderall | CC0 (sound page); field recording, not a video rip | 2:29.9 | V8s idling and revving (designer's request); a rev, not a drive-off. **Loud and burbly**; may need pitching up or softening. |

### sale coins (several coins)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `sale-coins/A_kenney-handleCoins.ogg` | https://kenney.nl/assets/rpg-audio | Kenney | CC0 (page; pack License.txt) | 25.4 KB | Several coins handled in one sound. |
| B | `sale-coins/B_kenney-handleCoins2.ogg` | https://kenney.nl/assets/rpg-audio | Kenney | CC0 | 13.1 KB | A second take of the coin handling. |
| C | `sale-coins/C_kenney-chips-handle-1.ogg` | https://kenney.nl/assets/casino-audio | Kenney | CC0 (page; pack License.txt) | 9.4 KB | A few small clinks, a cash-box feel. |

### buy upgrade (fuller, warm)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `buy-upgrade/A_kenney-jingles-PIZZI00.ogg` | https://kenney.nl/assets/music-jingles | Kenney | CC0 (page; pack License.txt) | 10.4 KB | Pizzicato jingle: warm and acoustic. |
| B | `buy-upgrade/B_kenney-jingles-PIZZI05.ogg` | https://kenney.nl/assets/music-jingles | Kenney | CC0 | 10.3 KB | A second pizzicato phrase. |
| C | `buy-upgrade/C_kenney-jingles-SAX00.ogg` | https://kenney.nl/assets/music-jingles | Kenney | CC0 | 10.3 KB | Sax phrase: fuller and warm. |

### patch planting (soft rustle or sparkle)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `patch-plant/A_kenney-pluck_002.ogg` | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 6.9 KB | The plucked sparkle, second take (pluck_001 rejected). |
| B | `patch-plant/B_freesound-151229-grassy-footstep.ogg` | https://freesound.org/people/OwlStorm/sounds/151229/ | OwlStorm | CC0 (sound page) | 0:00.41 | A soft grass step: a weak rustle. |
| C | `patch-plant/C_opengameart-magical_1.ogg` | https://opengameart.org/content/magic-spell-sfx | JaggedStone | CC0 (OGA page) | 59 KB | Magic sparkle: more fantasy than meadow. |

### hint appear
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `hint-appear/A_kenney-bong_001.wav` | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 0.13 s | The original candidate, a light bong. |
| B | `hint-appear/B_kenney-confirmation_002.ogg` | https://kenney.nl/assets/interface-sounds | Kenney | CC0 | 14.2 KB | A soft confirmation chime. |
| C | `hint-appear/C_kenney-twoTone1.ogg` | https://kenney.nl/assets/digital-audio | Kenney | CC0 (page; pack License.txt) | 7.4 KB | A soft two-tone chime, a little brighter. |

### honey pour (gap)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `honey-pour/A_freesound-844713-honey-stir.ogg` | https://freesound.org/people/TSP-Talk/sounds/844713/ | TSP-Talk | CC0 (sound page) | 0:27.7 | **Stand-in only**: a spoon stirring honey tea, not a pour. |

No CC0 pour found: Freesound 421184 and 20219 show no CC0 licence; the OGA waterflow recording is CC0 but MP3 only.

### bee hum loop
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `bee-hum/A_freesound-400169-bee-swarm.ogg` | https://freesound.org/s/400169 | chromakei | CC0 (sound page) | 0:29.97 | A swarm in an aspen: the sustained hum closest to a hive. |
| B | `bee-hum/B_freesound-569181-bee-crepine.ogg` | https://freesound.org/people/felix.blume/sounds/569181 | felix.blume | CC0 (sound page) | 1:06.2 | A single bee close up: a light, steady buzz. |
| C | `bee-hum/C_freesound-584758-bee-single.ogg` | https://freesound.org/s/584758 | felix.blume | CC0 (sound page) | 2:02.6 | A second single bee. Loop point not tested. |

### Held back (CC0, over 1 MB)
- Bee window buzz: https://freesound.org/people/Sonicquinn/sounds/435820 (Sonicquinn, CC0; preview 1.14 MB).
- Long dry grass rustle: https://freesound.org/people/felix.blume/sounds/146436 (felix.blume, CC0; preview 1.67 MB); a better rustle than patch B.

### Licence flags for Connie (round 1)
- Kenney packs, Freesound picks (CC0 on each sound page; lq previews, not originals) and OGA magical_1: CC0, no attribution needed.
- V8 rows: CC0 field recordings; no make or GM name in any file name or row (trademark).
- Not used: OGA `racing-car-engine-sound-loops` (a comment mentions an attribution licence); `motor-sound-effect` and `waterflow-sound` (MP3 only); Freesound 274460 and 61261 (not CC0); 144454 (CC-BY 3.0).

## Vote round 2 candidates
Moments from the designer's round-2 list (2026-12-01): drive-off, sale coins, buy upgrade, hint, patch planting, honey pour, bee hum (optional). Files are in `audio/sfx-harvest-loop/vote-r2/<moment>/`. Rules kept: no file in two sections; no round-1 file repeated (none of the round-1 files, kept or rejected, is used here); no Freesound lq preview. Nothing was listened to: each "why" comes from the page description, the file header or the bitrate. Durations come from the page where it gives one, the cut length for trimmed files, and otherwise an estimate from size and bitrate (marked "est."). Every file is under 1 MB.

**Freesound note:** the only Freesound file here (felix.blume 146436) comes from its hq MP3 preview, because the original WAV needs a login. Its licence was read on the sound page (CC0). **Trims:** the BigSoundBank MP3s and the 146436 preview were cut to a byte budget at a frame boundary, from the start of the file, with no fade, so a cut end may click. The car WAV was cut to its first 5 s.

**Designer's verdicts (votes read 2026-12-01, `game/reports/votes/sfx-r2/decisions.json`):** bee hum A yes (played faint). Maybe: drive-off A (needs adjusting), hint C (close, adjust), coins A (too slow: wants several coins dropped into a satchel) and coins B. All no: buy upgrade, patch planting, honey pour. Best so far where round 2 found nothing: buy upgrade round 1 A, patch round 1 B (louder).

### truck drive-off (small, cute putter pulling away)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `truck-drive-off/A_bigsoundbank-0499-small-tractor.ogg` | https://bigsoundbank.com/small-tractor-s0499.html | BigSoundBank (no person named) | CC0 (public domain), "Free and royalty-free" (page) | 0:23 | A small tractor engine: it drives toward the mic, makes a U-turn and drives away. That is the drive-off itself, not a revving engine. Check it is not the same recording as the rejected Freesound 156828 (no link between them is known). |
| B | `truck-drive-off/B_opengameart-car1-5s.wav` | https://opengameart.org/content/car-1-1 | Yaroslav_Novikov | CC0 (OGA "License(s): CC0") | 5.0 s (cut from the start; original about 2.85 MB WAV) | A moving car, not a putter. Weaker fit: it may be too sporty or too loud for a cozy truck. |

*Gap:* no small putter or drive-away with a CC0 licence was found beyond A.

### sale coins (several coins landing in a cash box or jar)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `sale-coins/A_bigsoundbank-0194-coins-pot-6s.mp3` | https://bigsoundbank.com/detail-0194-coins-2.html | BigSoundBank (no person named) | CC0 (public domain), "Free and royalty-free" (page) | 6.3 s (cut from 0:43; description: "45 coins falling into a small terracotta pot") | Real coins landing in a container: the closest to coins going into a jar. The first 6 s is the drop, so it is not a long ending. |
| B | `sale-coins/B_opengameart-syncopika-coinsounds011015.ogg` | https://opengameart.org/content/coin-sounds | syncopika | CC0 (OGA "License(s): CC0") | est. 19 s (383 KB, about 159 kbps) | "Some coin sounds I recorded today with real coins", tagged coins, jingling, bank: a real recording with a small cluster of coins. |
| C | `sale-coins/C_opengameart-jalastram-3-coins.ogg` | https://opengameart.org/content/coins-sounds | jalastram (Jesús Lastra) | **CC-BY 3.0** (OGA "License(s): CC-BY 3.0"; needs credit, see flags) | est. 1.3 s (53 KB) | Coins recorded on a condenser microphone: a real, dry set of coins, a short one. Only if A and B are too busy. |

### buy upgrade (fuller, warm; near the PIZZI00 pizzicato)
Kenney Music Jingles (OGA pack, 17 cues in 5 groups). The round-1 PIZZI names match this pack's PIZZA files by size (PIZZI00 is 10.4 KB, like PIZZA00), so the new picks are other pizzicato files and one steel-pan cue. No SAX file and no PIZZI05 (both rejected) is used.

| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `buy-upgrade/A_kenney-jingles-PIZZA07.ogg` | https://opengameart.org/content/85-short-music-jingles | Kenney | CC0 (OGA "License(s): CC0"; the zip's license.txt "License (CC0)") | est. size 19 KB | The largest pizzicato cue in the set (19 KB, against 10 KB for PIZZI00): a fuller plucked phrase in the same warm family. |
| B | `buy-upgrade/B_kenney-jingles-STEEL00.ogg` | https://opengameart.org/content/85-short-music-jingles | Kenney | CC0 (as above) | est. size 16 KB | Steel-pan cue: warm, rounder and not digital. A different timbre from the pizzicato, so it can be compared with it. |
| C | `buy-upgrade/C_kenney-jingles-PIZZA01.ogg` | https://opengameart.org/content/85-short-music-jingles | Kenney | CC0 (as above) | est. size 17 KB | The next pizzicato cue after PIZZI00: the nearest sibling of the one the designer said was "getting close". |

### hint appear (soft, organic, not digital)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `hint-appear/A_github-instrument-tones-kalimba-Cs4.ogg` | https://github.com/Goodboycat/instrument-tones (file `kalimba/Cs4.ogg`) | Goodboycat (repo); recording from the Versilian Community Sample Library (VCSL) | CC0-1.0 (repo index.json row: "licence": "CC0-1.0"; the repo's MIT code licence does not cover the samples) | 3.1 s | A single kalimba note: plucked, wooden and soft. |
| B | `hint-appear/B_github-instrument-tones-marimba-G3.ogg` | https://github.com/Goodboycat/instrument-tones (file `marimba/G3.ogg`) | Goodboycat (repo); VCSL marimba | CC0-1.0 (index.json row) | 4.0 s (faded) | A lower marimba note: warmer and rounder than the kalimba, still wooden. |
| C | `hint-appear/C_opengameart-railkill-kalimba-two-notes.wav` | https://opengameart.org/content/kalimba-two-notes | railkill | CC0 (OGA "License(s): CC0") | est. 0.9 s (162 KB WAV, stereo, 16-bit) | Two plucked kalimba notes: a clear, organic "something new" cue, the same instrument family as A. |

### patch planting (louder soil or grass rustle)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `patch-plant/A_freesound-146436-dry-grass-trim42s.mp3` | https://freesound.org/people/felix.blume/sounds/146436/ | felix.blume | CC0 (sound page: "Creative Commons 0") | 42.5 s cut from 3:00 (hq MP3 preview, about 170 kbps, 900 KB) | Dry grass rustling in the wind: the louder rustle the designer asked for. It is the held-back file from round 1, now under 1 MB. Trim it to the first seconds of the rustle in Godot. |
| B | `patch-plant/B_bigsoundbank-0908-wind-tall-grass-trim22s.mp3` | https://bigsoundbank.com/wind-in-tall-grass-s0908.html | BigSoundBank (no person named) | CC0 (public domain), "Free and royalty-free" (page) | 22.5 s cut from 1:26 | Wind moving through tall grass: a soft, long grass bed rather than a planting hit. A weaker fit; use only as a background under a sparkle. |

*Gap:* no CC0 soil-digging or planting hit was found on BigSoundBank (its "soil" and "dirt" searches gave nothing usable).

### honey pour (thick, slow liquid)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `honey-pour/A_opengameart-rubberduck-slime_09.ogg` | https://opengameart.org/content/40-cc0-water-splash-slime-sfx | rubberduck | CC0 (OGA "License(s): CC0") | est. 0.5 s (33 KB) | A slime squelch from the pack: thick and viscous, the nearest to a slow goo. **Not a pour**: it is a stand-in, and the designer may reject it as round 1 rejected the honey stir. |

*Gap:* no CC0 honey or thick pour was found. The BigSoundBank, OGA and Freesound searches gave only paid or unlicensed honey pours.

### bee hum loop (optional)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `bee-hum/A_bigsoundbank-0797-bumblebee-window-trim22s.mp3` | https://bigsoundbank.com/bumblebee-against-a-window-s0797.html | BigSoundBank (no person named) | CC0 (public domain), "Free and royalty-free" (page) | 22.5 s cut from 1:46 | A bumblebee buzzing against a window: a steady, soft buzz. **Not a loop** (loop point untested), and likely loud close up, so it may only fit at a distance-based volume. |

*Gap:* no CC0 soft bee loop was found. The directory.audio bee collection (20 CC0 bee recordings, including a 6:54 bee colony) gives only 96 kbps previews, with a login for the originals, so it is excluded under the no-low-bitrate rule.

### Licence flags for Connie (round 2)
- **CC-BY 3.0, attribution needed in the credits:** `sale-coins/C_opengameart-jalastram-3-coins.ogg` (jalastram, "Coins sounds", https://opengameart.org/content/coins-sounds). Not needed if this file is not picked. Credit line if picked: "Coins sounds by jalastram (Jesús Lastra), CC-BY 3.0, https://opengameart.org/content/coins-sounds".
- **CC0** (no attribution required; commercial use allowed): every other pick: BigSoundBank (page "CC0 (public domain)"), Kenney Music Jingles (OGA; zip license.txt), OGA syncopika, railkill, rubberduck and Yaroslav_Novikov, the Goodboycat instrument-tones rows (`CC0-1.0`, from VCSL), and Freesound felix.blume 146436 (CC0 on the sound page).
- **Unclear or excluded:** directory.audio items say "Creative Commons 0" on the page but give only 96 kbps previews, so none are used. The BigSoundBank licence page itself returned 403, so each BigSoundBank licence was taken from its sound page.
- **Possible overlap to check:** the BigSoundBank small tractor (0499) may or may not be the same recording as Freesound 156828 (rejected in round 1); its uploader is not named on the page.

## Vote round 3 candidates
Moments from the designer's round-3 list (2026-12-01): sale coins, honey pour, buy upgrade, patch planting. Files are in `audio/sfx-harvest-loop/vote-r3/<moment>/`. Rules kept: no file in two sections; no round-1 or round-2 file reused; no Freesound lq preview (every Freesound file is the hq MP3 preview, the originals need a login); every file under 1 MB. All picks are CC0. Nothing was listened to: each "why" comes from the sound's page description, its length and its size. Under the Foley rule (designer's addition), each row says what the sound really is. Votes are on Design Votes, section "Sound effects, round 3" (`game/reports/votes/sfx-r3/notes.json`).

**Trims:** two files were over 1 MB and were cut from the start to a 900,000-byte budget at no frame boundary, with no fade, so the end may click: `honey-pour/A` (olive oil canister, the opening of the canister comes first) and `patch-plant/C` (trowel in stoney dirt). Everything else is whole. No pitch shift was done (no audio tool in the run).

**Designer's verdicts (votes read 2026-12-01, `game/reports/votes/sfx-r3/decisions.json`):** picked sale coins A (cut into sections, a random one per sale) and patch planting A (adjust: too slow). Maybe: coins C, honey pour B (try pitching down and slowing), patch B. All no: buy upgrade (celesta too long); round 1's PIZZI00 maybe stays the best.

### sale-coins (several coins into a satchel or bag; quick)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `sale-coins/A_freesound-439221-bag-of-coins-drop.mp3` | https://freesound.org/people/abramovichalex/sounds/439221/ | abramovichalex | CC0 (sound page: "Creative Commons 0") | 8.6 s | Real coins dropped into a bag ("drop bag of coins"): the closest match to coins falling into a satchel. The burst is at the start. |
| B | `sale-coins/B_freesound-336580-coins-in-cloth-09.mp3` | https://freesound.org/people/Anthousai/sounds/336580/ | Anthousai | CC0 (sound page) | 1.3 s | Coins dropped onto a bowl covered with a folded blanket: a soft, muffled cloth burst, as quick as the brief asks. Foley: coins into cloth, a bag in all but name. |
| C | `sale-coins/C_freesound-336574-coins-in-cloth-02.mp3` | https://freesound.org/people/Anthousai/sounds/336574/ | Anthousai | CC0 (sound page) | 1.2 s | A second cloth take from the same pack: a shorter, softer cluster of coins. |

Note: the Anthousai pack page shows no licence, so each take's own sound page was read (all three say "Creative Commons 0").

### honey pour (thick, slow liquid; no slime, no stir)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `honey-pour/A_freesound-264455-olive-oil-canister-pour-trim.mp3` | https://freesound.org/people/PhilllChabbb/sounds/264455/ | PhilllChabbb | CC0 (sound page) | original 56.9 s; cut to 900 KB from the start | Foley: olive oil poured from a canister into a glass bottle. Oil is thicker than water, so it is nearer a slow honey drizzle. The canister opening comes first, so the pour may sit late in the clip. |
| B | `honey-pour/B_freesound-423488-slow-water-pour.mp3` | https://freesound.org/people/swordofkings128/sounds/423488/ | swordofkings128 | CC0 (sound page) | 17.4 s | Foley: water poured slowly from a cup into a bowl. Thin, not thick; may need pitching down in Godot. |
| C | `honey-pour/C_freesound-432349-liquid-into-ice-glass.mp3` | https://freesound.org/people/ericlichtenberg/sounds/432349/ | ericlichtenberg | CC0 (sound page) | 17.9 s | Foley: a liquid poured into a glass filled with ice. The ice clinks make it busy; the weakest of the three. |

*Gap:* no CC0 honey or syrup was found on Freesound or OpenGameArt. The freesoundsite.com "Thick Syrup Flow" pack and the Sonilo honey drizzle were not used (third-party terms; Sonilo requires credit).

### buy upgrade (warm, cozy purchase cue; acoustic, not Kenney jingles)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `buy-upgrade/A_freesound-879801-celesta-chime-descending.mp3` | https://freesound.org/people/Qvantor/sounds/879801/ | Qvantor | CC0 (sound page; pack: "CC0: free for any use, no credit needed") | 2.0 s | A celesta: a soft keyboard-bell sound with a descending run. Acoustic and warm, a "ka-ching" with no cash register. |
| B | `buy-upgrade/B_freesound-879799-music-box-chime.mp3` | https://freesound.org/people/Qvantor/sounds/879799/ | Qvantor | CC0 (sound page; pack as above) | 2.9 s | A music box chime: a small, cozy tinkle, warmer than the Kenney pizzicato. |
| C | `buy-upgrade/C_opengameart-childs-xylophone-1.ogg` | https://opengameart.org/content/childrens-xylophone | AntumDeluge (per search snippet; the page was not fetched) | CC0 (OGA "License(s): CC0") | OGG 8.5 KB, length not measured | A toy xylophone: a swipe across the keys and a few notes. Friendly, but more playful than cozy. |

*Gap:* no CC0 short ukulele or marimba phrase was found. Round 1's PIZZI00 (maybe) is unchanged.

### patch planting (soft but clearly audible soil hit; louder than a footstep; not wind or grass)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `patch-plant/A_freesound-696531-potting-soil-trowel.mp3` | https://freesound.org/people/dhallcomposer/sounds/696531/ | dhallcomposer | CC0 (sound page) | 18.5 s | Foley: a hand digging into a bag of potting soil, a soft shuffle of dirt: the real planting texture. |
| B | `patch-plant/B_freesound-382642-flour-bag-counter.mp3` | https://freesound.org/people/bbrocer/sounds/382642/ | bbrocer | CC0 (sound page) | 6.2 s | Foley: a bag of flour dropped onto a counter. A soft, short thud, like a fist pressed into a sack; louder than a footstep. |
| C | `patch-plant/C_freesound-871629-trowel-stoney-dirt-trim.mp3` | https://freesound.org/people/innov8_Music/sounds/871629/ | innov8_Music | CC0 (sound page) | original 47.1 s; cut to 900 KB from the start | A trowel in stoney dirt, with some metallic ticks from the blade: the most literal, but busier. |

*Gap:* no CC0 soft planting hit was found on BigSoundBank.

### Licence flags for Connie (round 3)
- **CC0, no attribution required, commercial use allowed:** every pick in this section; each Freesound page reads "Creative Commons 0"; the Anthousai takes were checked one by one; OGA children's xylophone "License(s): CC0".
- **No CC-BY pick this round.**
- **Not used:** Freesound lq previews (rule); the Sonilo honey drizzle (AI, credit required); the freesoundsite.com "Thick Syrup Flow" pack (licence not checked at source); any non-CC0 sound (e.g. TobyNT-SFX "coins-in-pouch", Attribution 4.0; YeshniGounden shampoo squeeze, NC).

## Vote round 4 candidates
Moments from the designer's round-4 cuts (votes read 2026-12-02, `game/reports/votes/sfx-cuts-r4/decisions.json`): honey glug, plant thump, crank loop, truck drive-off. Files are in `audio/sfx-harvest-loop/vote-r4/<moment>/`, each folder with a `notes.json`. Rules kept: CC0 only, read on each sound's own page; no file reused from rounds 1-3; no file in two sections; Freesound files are the hq MP3 preview; no voices. Nothing was listened to: each "why" comes from the page description, tags and length. Under the Foley rule, each row says what the sound really is. No file was cut (the 1 MB cap was dropped 2026-12-02; the lead cuts with `sfx_cuts.py`).

**Files over 1 MB (kept whole):** `truck-drive-off/B` (1.28 MB) and `truck-drive-off/C` (1.03 MB).

### honey glug (thick, slow glug from a bottle; no slime, no stir, no slow water)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `honey-glug/A_freesound-206154-wine-glug.mp3` | https://freesound.org/s/206154/ | ahill86 | CC0 (sound page) | 12.9 s | Foley: wine glugging from a bottle into a glass (tagged glug). A thin liquid, not thick: the nearest glug in the set. |
| B | `honey-glug/B_freesound-381399-wine-bottle-pour.mp3` | https://freesound.org/s/381399/ | BeeProductive | CC0 (sound page) | 24.9 s | Foley: a wine bottle opened and poured into a glass (tagged glug, pour). Thin liquid; the cork opening comes first, so the glug sits after it. |
| C | `honey-glug/C_freesound-264121-bottle-cork-shake.mp3` | https://freesound.org/people/kessir/sounds/264121/ | kessir | CC0 (sound page) | 36.4 s | Foley: a small corked bottle opened, then shaken with liquid inside. The slosh is closer to a viscous shake than a pour. |

*Gap:* no CC0 syrup, honey or thick oil pour was found. All three are thin liquids. **Considered, not downloaded:** Freesound 680616 (unfa, CC0: a syringe drawing water from a jug, raw, 4 min); Freesound 79145 (Attribution 3.0, water bottle slosh); Freesound 408423 (Attribution NonCommercial 4.0, cork pop); Freesound 531445 and 256861 (licence not read); the OGA glass bottle (open and close) page (403, licence unconfirmed). Syrup upends on Soundstripe and the Motion Array syrup pour are paid.

### plant thump (one short hit: a pot set down or a soil pat)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `plant-thump/A_freesound-323725-thunk.mp3` | https://freesound.org/s/323725/ | Reitanna | CC0 (sound page) | 0.39 s | Foley: a short dull thunk, filed as "putting something down" (tags thud, thump). A single hit, not a bag. The surface is not named, so it may be wood rather than soil. |

*Gap: one pick only.* **Considered, not downloaded:** Freesound 392008 (burbujafilms, CC0, 42.5 s: a heavy bag landing on dirt and leaves; the flour-bag family rejected in round 3); Freesound 503672 (RavenWolfProds, CC0, 10.8 s: a shovel stabbed into a bucket of dirt several times, not one hit); Freesound 618316 (chonkdonk, CC0: a trowel in bird seed, a dig already covered by round 1); OGA node 138434 (dig underground: CC-BY 4.0). BigSoundBank searches for soil, dirt, earth, thud and pot gave nothing usable. Soundstripe pot-on-soil clips are paid. **Needs** a second hunt or a designer recording of a soil pat.

### crank loop (a crisp ratchet or hand crank; loopable)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `crank-loop/A_bigsoundbank-0901-manual-winch-1.mp3` | https://bigsoundbank.com/manual-winch-1-s0901.html | BigSoundBank (no person named) | CC0 (page: "CC0 (public domain): Free and royalty-free") | 0:09 | Foley: the crank of a manual winch, a single action in the ratchet category. Crisp mechanical clicks. Not a continuous loop: a loop would need building. |
| B | `crank-loop/B_bigsoundbank-0902-manual-winch-2.ogg` | https://bigsoundbank.com/manual-winch-2-s0902.html | BigSoundBank (no person named) | CC0 (page, as above) | 0:18 | Foley: a second manual winch crank take, ratchet category. OGG (about 560 KB). |
| C | `crank-loop/C_bigsoundbank-2539-coffee-grinder-3.mp3` | https://bigsoundbank.com/coffee-grinder-3-s2539.html | BigSoundBank (no person named) | CC0 (page, as above) | 0:10 | Foley: an old coffee grinder turned by its hand crank: a steady mechanical turn, the closest to a crank handle. MP3 (236 KB), not the OGG, which is low bitrate. |
| D | `crank-loop/D_freesound-108849-ratchet1.mp3` | https://freesound.org/s/108849/ | orestes910 | CC0 (sound page: "Creative Commons 0") | 20.1 s | Foley: a mechanical ratchet clicking, tagged ratchet and socket. The most literal ratchet in the set. hq MP3 preview. |

*Gap:* no CC0 continuous crank loop was found; the loop points of A to D are untested. **Considered, not downloaded:** Freesound 171510 (esperar, CC0: a pipe-wrench chain ratchet that slows at the end); Freesound 60082, 212973 and 92618 (NonCommercial or Attribution, not CC0); BigSoundBank chain hoists 1133 and 1134 (CC0, a winch raised or lowered, not a crank). The OGA clock-wind pack (round 1's source) is not reused.

### truck drive-off (a small vehicle pulling away; not a V8, not a tractor)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `truck-drive-off/A_bigsoundbank-0189-car-starting-departure.ogg` | https://bigsoundbank.com/car-starting-and-departure-s0189.html | BigSoundBank (no person named) | CC0 (page: "CC0 (public domain)") | 0:25 | Foley: a Citroen Saxo 1.1, a small car, starting and then leaving ("departure"). The closest small-vehicle pull-away. It is a car, not a van, so check the engine suits a cozy truck. |
| B | `truck-drive-off/B_freesound-481695-vintage-car-start-away.mp3` | https://freesound.org/people/craigsmith/sounds/481695/ | craigsmith | CC0 (sound page: "Creative Commons 0") | 58.4 s | Foley: vintage cars starting and driving off, with crickets. A cute old-car feel; the drive-off is in the first part. 1.28 MB, kept whole. |
| C | `truck-drive-off/C_freesound-437993-vintage-car-ins-outs.mp3` | https://freesound.org/people/craigsmith/sounds/437993/ | craigsmith | CC0 (sound page: "Creative Commons 0") | 47.0 s | Foley: a vintage automobile sputters to life, drives off into the distance, returns and brakes. The drive-off is the first half. 1.03 MB, kept whole. |

*Gap:* no CC0 small truck, van, tuk-tuk, moped or scooter pulling away was found. **Considered, not downloaded:** BigSoundBank scooter passage (s0533, CC0: a passage, not a pull-away); BigSoundBank car in reverse #2 (s0848, CC0: a Peugeot 106 reversing); BigSoundBank truck engine #2 (s1443, CC0: a truck backing off, not small); Freesound 168847 (AchimEngels, CC0: a 1938 motorbike cold start, stationary); Freesound 697379 (electric scooter wheel spin). Soundstripe, Artlist and Pond5 pull-aways are paid.

### Licence flags for Connie (round 4)
- **CC0, no attribution required, commercial use allowed:** every pick in this section. Each Freesound page reads "Creative Commons 0". Each BigSoundBank pick's own page reads "CC0 (public domain): Free and royalty-free".
- **Not picked, and not CC0 (listed so no one picks them by mistake):** Freesound 79145 (Attribution 3.0), 408423 (Attribution NonCommercial 4.0), 60082 (Attribution NonCommercial 4.0), 212973 (Attribution 4.0), 92618 (Attribution 4.0). The CC0 files considered but not picked are 168847, 392008, 503672, 618316 and 171510.

## Vote round 5 candidates
Moment from the designer's round-6 cuts (votes read 2026-12-02, `game/reports/votes/sfx-cuts-r6/decisions.json`): crank loop only. The designer liked the coffee grinder for its gears, found its 2000 Hz cut right, and felt it was "too coarse" (the grain of the beans). The ask: a smoother, gentle gear crank, gears audible, no grinding grain or harsh clicks, able to loop while the player turns it. Files are in `audio/sfx-harvest-loop/vote-r5/crank-loop/`, with a `notes.json`. Rules kept: CC0 only, read on each sound's own page (each page reads "Creative Commons 0", publicdomain/zero/1.0); no file reused from rounds 1-4 (the round 4 BigSoundBank grinder 2539 and the winches are not in this set); Freesound files are the hq MP3 preview; no voices. Nothing was listened to: each "why" comes from the page description, tags and length. Under the Foley rule, each row says what the sound really is. No file was cut; the largest is 1.32 MB.

*Loop note:* none of these is a seamless loop yet. Each is a single run of 14 to 73 s; the lead finds a seam with `sfx_cuts.py` before the cuts round.

### crank loop, round 5 (gentle gear crank; gears audible, no grain, no harsh clicks; can loop while turned)
| Letter | File | URL | Author | Licence as read | Duration | Why |
|---|---|---|---|---|---|---|
| A | `crank-loop/A_freesound-155390-hand-crank-generator-slow.mp3` | https://freesound.org/s/155390/ | epichero | CC0 (sound page: "Creative Commons 0") | 22.1 s | Foley: a small hand-crank generator turned slowly to moderately, no bulb. Tagged gears, crank, slow, whir: the closest to a smooth gear crank in the set. |
| B | `crank-loop/B_freesound-155391-hand-crank-generator-fast.mp3` | https://freesound.org/s/155391/ | epichero | CC0 (sound page: "Creative Commons 0") | 14.7 s | Foley: the same generator turned fast. A faster gear whirr for the high tap rate end of the speed-up loop; pairs with A. |
| C | `crank-loop/C_freesound-418791-antique-coffee-grinder-empty.mp3` | https://freesound.org/s/418791/ | alexanderdanner | CC0 (sound page: "Creative Commons 0") | 63 s | Foley: a 1930s antique coffee grinder turned empty, at various speeds. Same gears the designer liked, with no beans, so no grain. Tagged gears, crank, mechanical. |
| D | `crank-loop/D_freesound-535021-gears-clinking-drill-press.mp3` | https://freesound.org/s/535021/ | Ted_Erski | CC0 (sound page: "Creative Commons 0") | 73.3 s | Foley: an antique hand-cranked drill press, gears turning with a steady clink. Risk: the title says "grinding gears", which may bring back the grain. Kept for the gear character. |
| E | `crank-loop/E_freesound-635398-music-box-crank.mp3` | https://freesound.org/s/635398/ | Ram_boli | CC0 (sound page: "Creative Commons 0") | 21.5 s | Foley: a music box being cranked, the tines twisted as the box turns; the tune is only a few seconds. Tagged crank, folly, metal. A music-box mechanism with the tune quiet or cut, as the designer allowed. |

*Gap:* no CC0 continuous, seamless crank loop was found. Every pick is a single run, so a loop would need building and checking. The page descriptions do not say whether the gears are smooth or ratchet-like. **Considered, not downloaded:** Freesound 731365 (moodyfingers, CC0, 0.5 s: a short music-box crank, too short to loop; the uploader asks that the sound is not used to train AI models); Freesound 732943 (moodyfingers, CC0, 2.6 s: a single G5 note from a music box; same AI-training request); Freesound 744367 (AudioPapkin, CC0, 5.4 s WAV 3.0 MB: a manual hand drill into metal, a drilling action, not a gentle turn); Freesound 865754 (Filmscore, CC0, 14.6 s: a jack-in-the-box wound with a tune that ends in the lid springing open and a clown popping out, a pop ending that is not a loop); Freesound 676855, 485516 and 613091 (music-box tunes, mostly the melody, not the crank). Round 4's BigSoundBank coffee grinder 2539 is not reused. Egg beater and hand mixer searches on BigSoundBank found hand mixers only (1752, 1755, electric), so the egg beater idea was not carried forward.

### Licence flags for Connie (round 5)
- **CC0, no attribution required, commercial use allowed:** every pick in this section. Each Freesound page reads "Creative Commons 0" (publicdomain/zero/1.0).
- **Uploader request, not a licence term (no action unless Connie wants one):** the moodyfingers music-box sounds (731365, 732943) ask that the sound is not used to train AI models and not used in obscene, political or hateful content. Neither is picked. The page summaries read for A to E showed no such note.
