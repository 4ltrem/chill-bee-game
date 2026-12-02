# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/uncap-pop_pop-sounds-0_pop1.wav` | 0.060 | -0.46 | -12.54 | 0.000 | 0.010 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/bucket-land_kenney_drop_001.wav` | 0.132 | 2.13 | -13.95 | 0.000 | 0.090 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/crank-loop_clock-wind_tickloop-amp.wav` | 1.223 | -31.52 | -47.72 | 0.000 | 0.190 | 7: 0.00, 0.23, 0.46, 0.52, 0.72, 0.95 ... | 4 | jump 15.03 dB, step 0.00189, end 1.223 s (click) |
| `audio/sfx-harvest-loop/vote-r3/honey-pour/B_freesound-423488-slow-water-pour.mp3` | 17.389 | -0.72 | -24.82 | 0.020 | 0.020 | 96: 0.01, 0.10, 0.16, 0.30, 0.38, 0.53 ... | 2 | - |
| `audio/sfx-harvest-loop/lid-pop_0f9ran_pop_.ogg` | 0.067 | -2.09 | -14.8 | 0.000 | 0.010 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/vote-r1/jar-clink/C_kenney-impactGlass_medium_000.ogg` | 0.540 | 1.87 | -19.41 | 0.000 | 0.280 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/vote-r1/truck-start/A_freesound-500193-diesel-start.ogg` | 18.080 | -1.75 | -23.34 | 1.080 | 1.040 | 8: 0.00, 1.08, 1.32, 1.48, 1.62, 2.33 ... | 0 | - |
| `audio/sfx-harvest-loop/vote-r2/truck-drive-off/A_bigsoundbank-0499-small-tractor.ogg` | 22.224 | 0.32 | -15.56 | 0.120 | 0.050 | 1: 0.06 | 0 | - |
| `audio/sfx-harvest-loop/vote-r3/sale-coins/A_freesound-439221-bag-of-coins-drop.mp3` | 8.605 | -6.02 | -22.09 | 0.130 | 0.360 | 21: 0.11, 0.17, 0.23, 1.27, 1.33, 1.39 ... | 6 | - |
| `audio/sfx-harvest-loop/vote-r1/buy-upgrade/A_kenney-jingles-PIZZI00.ogg` | 0.494 | -3.11 | -14.55 | 0.000 | 0.000 | 2: 0.00, 0.13 | 0 | - |
| `audio/sfx-harvest-loop/vote-r3/patch-plant/A_freesound-696531-potting-soil-trowel.mp3` | 18.499 | -7.69 | -31.18 | 0.000 | 0.000 | 85: 0.00, 0.22, 0.58, 1.05, 1.21, 1.27 ... | 0 | - |
| `audio/sfx-harvest-loop/vote-r2/hint-appear/C_opengameart-railkill-kalimba-two-notes.wav` | 0.917 | 2.54 | -15.07 | 0.000 | 0.310 | 2: 0.00, 0.15 | 0 | - |
| `audio/sfx-harvest-loop/ui-tap_kenney_click_001.wav` | 0.115 | -1.26 | -19.6 | 0.000 | 0.100 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/ui-panel-open_kenney_open_001.wav` | 0.148 | -9.14 | -19.51 | 0.000 | 0.000 | 2: 0.00, 0.06 | 0 | - |
| `audio/sfx-harvest-loop/ui-panel-close_kenney_close_001.wav` | 0.148 | -9.09 | -19.62 | 0.000 | 0.000 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/victory_fupi_winfretless_0.ogg` | 3.785 | -3.99 | -16.72 | 0.000 | 1.660 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/meadow-bed_spring-spring_birds-wind-ambient.ogg` | 83.782 | -12.82 | -31.96 | 0.000 | 0.000 | 224: 0.00, 0.06, 0.24, 0.49, 1.22, 1.28 ... | 0 | jump 0.13 dB, step 0.00179/0.00426, end 83.774 s |
| `audio/sfx-harvest-loop/vote-r2/bee-hum/A_bigsoundbank-0797-bumblebee-window-trim22s.mp3` | 22.488 | -11.35 | -40.84 | 0.020 | 0.000 | 19: 0.02, 1.87, 2.05, 2.95, 3.06, 3.83 ... | 8 | jump 64.59 dB, step 0.00112, end 22.488 s (click) |
