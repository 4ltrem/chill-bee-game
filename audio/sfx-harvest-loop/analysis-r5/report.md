# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/vote-r5/crank-loop/A_freesound-155390-hand-crank-generator-slow.mp3` | 22.140 | 2.56 | -16.57 | 0.010 | 0.040 | 4: 0.01, 0.30, 1.28, 16.62 | 0 | - |
| `audio/sfx-harvest-loop/vote-r5/crank-loop/B_freesound-155391-hand-crank-generator-fast.mp3` | 14.695 | 2.11 | -17.66 | 0.010 | 0.090 | 47: 0.01, 0.28, 0.86, 1.39, 1.60, 1.84 ... | 1 | - |
| `audio/sfx-harvest-loop/vote-r5/crank-loop/C_freesound-418791-antique-coffee-grinder-empty.mp3` | 62.949 | -10.34 | -35.89 | 0.030 | 0.290 | 315: 0.00, 0.15, 0.27, 0.46, 0.67, 1.01 ... | 18 | - |
| `audio/sfx-harvest-loop/vote-r5/crank-loop/D_freesound-535021-gears-clinking-drill-press.mp3` | 73.259 | 2.8 | -20.22 | 1.640 | 1.180 | 434: 1.64, 1.85, 1.94, 2.00, 2.09, 2.25 ... | 2 | - |
| `audio/sfx-harvest-loop/vote-r5/crank-loop/E_freesound-635398-music-box-crank.mp3` | 21.452 | -17.5 | -48.18 | 0.400 | 0.000 | 105: 0.40, 0.50, 0.62, 0.72, 0.83, 0.92 ... | 96 | - |
