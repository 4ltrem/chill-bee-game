# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/cuts-r2/bee_hum/A_2-bees-x3.ogg` | 12.000 | -27.61 | -50.31 | 0.020 | 0.030 | 3: 0.02, 4.02, 8.02 | 2 | - |
| `audio/sfx-harvest-loop/cuts-r2/bee_hum/B_3-bees-x3.ogg` | 12.000 | -28.39 | -50.52 | 0.020 | 0.040 | 3: 0.02, 4.02, 8.02 | 2 | - |
| `audio/sfx-harvest-loop/cuts-r2/bee_hum/C_3-bees-wide-pitch-x3.ogg` | 12.000 | -28.63 | -50.38 | 0.020 | 0.020 | 3: 0.02, 4.02, 8.02 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r2/bee_hum/D_4-bees-x3.ogg` | 12.000 | -30.35 | -51.33 | 0.010 | 0.020 | 3: 0.03, 4.01, 8.01 | 0 | - |
| `audio/sfx-harvest-loop/cuts-r2/honey_pour/A_pour-rate0-5.ogg` | 6.000 | -0.62 | -22.72 | 0.000 | 0.040 | 34: 0.00, 0.06, 0.36, 0.54, 0.81, 0.90 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r2/honey_pour/B_pour-rate0-4.ogg` | 7.500 | -0.71 | -22.67 | 0.000 | 0.050 | 41: 0.00, 0.06, 0.32, 0.45, 0.54, 0.63 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r2/honey_pour/C_pour-rate0-6-tempo0-75.ogg` | 6.648 | -0.97 | -23.03 | 0.000 | 0.030 | 25: 0.00, 0.06, 0.38, 0.88, 1.51, 1.71 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r2/honey_pour/D_pour-rate0-5-tempo0-75.ogg` | 7.998 | -0.56 | -22.97 | 0.000 | 0.060 | 34: 0.00, 0.06, 0.32, 0.46, 0.80, 1.07 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r1/bee_hum/B_steady4s-farm-level-x3.ogg` | 12.000 | -28.89 | -51.63 | 0.020 | 0.030 | 12: 0.02, 0.87, 2.00, 2.39, 4.02, 4.87 ... | 2 | - |
