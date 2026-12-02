# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/vote-r4/crank-loop/A_bigsoundbank-0901-manual-winch-1.mp3` | 8.760 | -0.81 | -23.47 | 0.260 | 0.210 | 84: 0.25, 0.47, 0.62, 0.74, 0.84, 0.93 ... | 18 | - |
| `audio/sfx-harvest-loop/vote-r4/crank-loop/C_bigsoundbank-2539-coffee-grinder-3.mp3` | 9.840 | -0.53 | -20.53 | 0.180 | 0.290 | 19: 0.14, 0.20, 0.26, 0.35, 0.47, 1.21 ... | 1 | - |
| `audio/sfx-harvest-loop/vote-r4/crank-loop/D_freesound-108849-ratchet1.mp3` | 20.122 | -6.15 | -31.76 | 1.100 | 2.320 | 63: 1.10, 1.27, 1.38, 1.47, 1.55, 1.64 ... | 14 | - |
| `audio/sfx-harvest-loop/vote-r4/honey-glug/A_freesound-206154-wine-glug.mp3` | 12.871 | 1.18 | -21.04 | 0.570 | 2.690 | 57: 0.57, 0.86, 1.17, 2.08, 2.37, 2.60 ... | 4 | - |
| `audio/sfx-harvest-loop/vote-r4/honey-glug/B_freesound-381399-wine-bottle-pour.mp3` | 24.933 | 2.31 | -22.64 | 0.930 | 1.430 | 107: 0.39, 0.93, 2.51, 2.73, 2.92, 3.09 ... | 64 | - |
| `audio/sfx-harvest-loop/vote-r4/honey-glug/C_freesound-264121-bottle-cork-shake.mp3` | 36.438 | -1.44 | -26.49 | 0.280 | 0.970 | 85: 0.28, 3.01, 5.62, 7.86, 10.83, 10.96 ... | 52 | - |
| `audio/sfx-harvest-loop/vote-r4/plant-thump/A_freesound-323725-thunk.mp3` | 0.395 | -2.94 | -20.69 | 0.040 | 0.040 | 4: 0.04, 0.10, 0.20, 0.29 | 0 | - |
| `audio/sfx-harvest-loop/vote-r4/truck-drive-off/B_freesound-481695-vintage-car-start-away.mp3` | 58.407 | -7.96 | -27.18 | 0.000 | 0.000 | 61: 0.00, 0.25, 2.31, 3.13, 3.54, 3.76 ... | 6 | - |
| `audio/sfx-harvest-loop/vote-r4/truck-drive-off/C_freesound-437993-vintage-car-ins-outs.mp3` | 46.982 | -3.23 | -27.58 | 0.660 | 0.250 | 25: 0.68, 0.84, 0.98, 1.05, 1.48, 1.67 ... | 19 | - |
| `audio/sfx-harvest-loop/vote-r4/crank-loop/B_bigsoundbank-0902-manual-winch-2.ogg` | 17.060 | -0.35 | -24.27 | 0.100 | 0.230 | 166: 0.10, 0.24, 0.33, 0.87, 1.00, 1.10 ... | 69 | - |
| `audio/sfx-harvest-loop/vote-r4/truck-drive-off/A_bigsoundbank-0189-car-starting-departure.ogg` | 24.451 | -0.18 | -24.92 | 0.080 | 4.030 | 13: 0.07, 0.13, 0.37, 1.35, 8.85, 9.35 ... | 9 | - |
