# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/cuts-r1/bee_hum/A_steady4s-hive-level-x3.ogg` | 12.000 | -17.02 | -39.69 | 0.000 | 0.010 | 15: 0.00, 0.06, 0.87, 2.00, 2.38, 4.01 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/bee_hum/B_steady4s-farm-level-x3.ogg` | 12.000 | -28.89 | -51.63 | 0.020 | 0.030 | 12: 0.02, 0.87, 2.00, 2.39, 4.02, 4.87 ... | 2 | - |
| `audio/sfx-harvest-loop/cuts-r1/bee_hum/C_steady6s-hive-level-x3.ogg` | 18.000 | -13.32 | -38.66 | 0.000 | 0.000 | 15: 0.00, 2.37, 3.50, 3.88, 5.54, 6.01 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/bee_hum/D_steady6s-farm-level-x3.ogg` | 18.000 | -25.31 | -50.63 | 0.010 | 0.020 | 15: 0.01, 2.37, 3.50, 3.89, 5.54, 6.01 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/crank_loop/A_seam-preview.ogg` | 2.000 | -31.67 | -47.95 | 0.010 | 0.000 | 11: 0.02, 0.24, 0.30, 0.50, 0.73, 1.00 ... | 8 | - |
| `audio/sfx-harvest-loop/cuts-r1/crank_loop/B_whole-loop-x4.ogg` | 4.892 | -31.23 | -47.75 | 0.000 | 0.190 | 25: 0.00, 0.23, 0.46, 0.52, 0.72, 0.95 ... | 19 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/A_as-is.ogg` | 0.897 | 2.47 | -15.04 | 0.000 | 0.290 | 2: 0.00, 0.15 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/B_minus6db.ogg` | 0.897 | -3.55 | -21.04 | 0.000 | 0.290 | 2: 0.00, 0.15 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/C_rate0-9.ogg` | 0.997 | 2.42 | -15.05 | 0.000 | 0.320 | 2: 0.00, 0.17 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/D_short-tail.ogg` | 0.597 | 2.47 | -14.19 | 0.000 | 0.090 | 2: 0.00, 0.15 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/E_minus6db-short-tail.ogg` | 0.597 | -3.55 | -20.19 | 0.000 | 0.090 | 2: 0.00, 0.15 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/hint_appear/F_minus6db-rate0-9-short-tail.ogg` | 0.689 | -3.59 | -20.29 | 0.000 | 0.120 | 2: 0.00, 0.17 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/honey_pour/A_pour-rate0-85.ogg` | 3.529 | -1.6 | -22.91 | 0.000 | 0.040 | 18: 0.00, 0.06, 0.21, 0.36, 0.48, 0.59 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/honey_pour/B_pour-rate0-7.ogg` | 4.286 | -0.75 | -22.77 | 0.000 | 0.050 | 18: 0.00, 0.06, 0.26, 0.44, 0.58, 0.72 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/honey_pour/C_pour-rate0-6.ogg` | 5.000 | -0.43 | -22.72 | 0.000 | 0.030 | 31: 0.00, 0.06, 0.30, 0.42, 0.51, 0.68 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/meadow_bed/A_seam-preview.ogg` | 6.000 | -14.45 | -33.93 | 0.020 | 0.040 | 22: 0.02, 0.19, 0.28, 0.41, 0.58, 0.76 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/A_dig1-tempo1-0.ogg` | 2.000 | -9.51 | -29.15 | 0.000 | 0.050 | 13: 0.00, 0.19, 0.26, 0.44, 0.53, 0.65 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/B_dig1-tempo1-25.ogg` | 1.614 | -9.54 | -29.12 | 0.000 | 0.050 | 7: 0.00, 0.15, 0.24, 0.42, 0.54, 0.73 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/C_dig1-tempo1-5.ogg` | 1.332 | -11.5 | -29.36 | 0.000 | 0.040 | 9: 0.00, 0.14, 0.29, 0.35, 0.44, 0.61 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/D_dig1-rate1-3.ogg` | 1.538 | -9.99 | -29.11 | 0.000 | 0.040 | 9: 0.00, 0.14, 0.20, 0.42, 0.50, 0.56 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/E_dig2-tempo1-0.ogg` | 2.000 | -15.92 | -33.01 | 0.000 | 0.010 | 13: 0.00, 0.06, 0.12, 0.20, 0.29, 0.44 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/F_dig2-tempo1-25.ogg` | 1.615 | -16.14 | -33.36 | 0.000 | 0.030 | 9: 0.00, 0.07, 0.24, 0.38, 0.80, 0.86 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/G_dig2-tempo1-5.ogg` | 1.326 | -18.07 | -33.43 | 0.000 | 0.000 | 10: 0.00, 0.06, 0.14, 0.20, 0.30, 0.40 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/patch_plant/H_dig2-rate1-3.ogg` | 1.538 | -16.2 | -33.12 | 0.000 | 0.010 | 8: 0.00, 0.07, 0.24, 0.36, 0.76, 0.82 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/A_drop-1.ogg` | 0.427 | -7.89 | -24.28 | 0.030 | 0.040 | 3: 0.01, 0.07, 0.13 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/B_drop-2.ogg` | 0.447 | -7.2 | -23.79 | 0.020 | 0.040 | 3: 0.00, 0.06, 0.12 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/C_drop-3.ogg` | 0.471 | -7.41 | -23.32 | 0.020 | 0.070 | 2: 0.02, 0.08 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/D_drop-4.ogg` | 0.529 | -6.79 | -21.48 | 0.010 | 0.060 | 2: 0.01, 0.09 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/E_drop-5.ogg` | 0.457 | -7.0 | -21.33 | 0.010 | 0.040 | 2: 0.01, 0.07 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/F_drop-6.ogg` | 0.477 | -6.11 | -22.29 | 0.020 | 0.040 | 3: 0.01, 0.07, 0.13 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/sale_coins/G_drop-7.ogg` | 0.431 | -8.98 | -22.35 | 0.010 | 0.050 | 2: 0.01, 0.07 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/truck_drive_off/A_pullaway-3-6s.ogg` | 3.650 | 0.11 | -16.86 | 0.000 | 0.110 | 2: 0.00, 0.06 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/truck_drive_off/B_pullaway-3-6s-minus6db.ogg` | 3.650 | -5.77 | -22.86 | 0.000 | 0.110 | 2: 0.00, 0.06 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/truck_drive_off/C_peak-pullaway-4-6s.ogg` | 4.650 | 0.19 | -15.44 | 0.000 | 0.110 | 2: 0.00, 0.07 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/truck_drive_off/D_peak-pullaway-4-6s-minus6db.ogg` | 4.650 | -5.94 | -21.45 | 0.000 | 0.110 | 2: 0.00, 0.07 | 0 | - |
