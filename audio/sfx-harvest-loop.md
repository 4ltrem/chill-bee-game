---
author: andrew
type: audio
status: draft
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
