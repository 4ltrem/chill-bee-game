# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/cuts-r7/crank_loop/E_part5-44s-x3.ogg` | 9.000 | -2.31 | -28.55 | 0.000 | 0.000 | 67: 0.00, 0.07, 0.19, 0.27, 0.39, 0.46 ... | 0 | - |
| `audio/sfx-harvest-loop/cuts-r7/crank_loop/F_part6-53s-x3.ogg` | 9.000 | -3.18 | -27.65 | 0.000 | 0.000 | 77: 0.00, 0.14, 0.23, 0.29, 0.35, 0.45 ... | 0 | - |
