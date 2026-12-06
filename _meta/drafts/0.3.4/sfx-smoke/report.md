# SFX analysis

Made by `python -I _tools/sfx_cuts.py analyze`. Mono 22,050 Hz, 10 ms RMS frames; silence = below max(peak - 45 dB, -60 dBFS); envelopes are in `analysis.json`, waveforms in `<stem>.svg`.

| File | Duration s | Peak dBFS | Loudness dBFS | Head s | Tail s | Onsets | Gaps | Seam |
|---|---|---|---|---|---|---|---|---|
| `audio/sfx-harvest-loop/ui-tap_kenney_click_001.wav` | 0.115 | -1.26 | -19.6 | 0.000 | 0.100 | 1: 0.00 | 0 | - |
| `audio/sfx-harvest-loop/crank-loop_clock-wind_tickloop-amp.wav` | 1.223 | -31.52 | -47.72 | 0.000 | 0.190 | 7: 0.00, 0.23, 0.46, 0.52, 0.72, 0.95 ... | 4 | jump 15.03 dB, step 0.00189, end 1.223 s (click) |
