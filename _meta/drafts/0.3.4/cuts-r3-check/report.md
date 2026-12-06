# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/cuts-r3/bee_hum/A_long10s-2-bees-x2.ogg` | 20.800 | -24.35 | -49.79 | 0.010 | 0.030 | 16: 0.02, 0.53, 1.56, 3.16, 3.29, 4.01 ... | 2 | - |
| `audio/sfx-harvest-loop/cuts-r3/bee_hum/B_long10s-3-bees-x2.ogg` | 20.800 | -25.81 | -50.31 | 0.010 | 0.030 | 14: 0.02, 0.53, 1.56, 3.18, 4.01, 6.07 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/bee_hum/C_long10s-3-bees-wide-pitch-x2.ogg` | 20.800 | -25.35 | -50.19 | 0.010 | 0.020 | 8: 0.02, 1.66, 3.17, 4.29, 10.41, 12.06 ... | 2 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/A_rate0-4-lowpass2500.ogg` | 7.500 | -1.91 | -23.26 | 0.000 | 0.050 | 44: 0.00, 0.06, 0.32, 0.45, 0.54, 0.63 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/B_rate0-4-lowpass1500.ogg` | 7.500 | -4.15 | -24.04 | 0.000 | 0.030 | 44: 0.00, 0.06, 0.32, 0.45, 0.54, 0.63 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/C_rate0-35.ogg` | 8.571 | -0.46 | -22.62 | 0.000 | 0.070 | 49: 0.00, 0.20, 0.36, 0.51, 0.62, 0.73 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/D_rate0-35-lowpass2000.ogg` | 8.571 | -2.29 | -23.33 | 0.000 | 0.050 | 51: 0.00, 0.12, 0.20, 0.37, 0.51, 0.62 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/E_rate0-3-lowpass2000.ogg` | 10.000 | -1.44 | -23.12 | 0.000 | 0.060 | 54: 0.00, 0.14, 0.22, 0.60, 0.72, 0.84 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r3/honey_pour/F_rate0-3-lowpass1200.ogg` | 10.000 | -3.63 | -23.84 | 0.000 | 0.050 | 56: 0.00, 0.11, 0.22, 0.60, 0.72, 0.84 ... | 0 | - |
