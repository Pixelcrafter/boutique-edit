# JX-08 CC mapping (first version)

Sources: Roland JX-08 Reference, *MIDI Implementation Chart (Part)* v1.00 (CC numbers and names) and the community
list on midi.guide (value assignment of waveforms, ranges and the portamento switch). The chart only names the CCs,
it does not describe values. The table lives in `BoutiqueEdit/Modules/JX08/Model/JX08ParameterMap.swift`.

Everything marked **verify** is a guess and has to be checked on the device (the module was built without it).

| Section | Parameter | CC | Values / remark |
| --- | --- | --- | --- |
| LFO | Rate | 29 | 0...127 |
| LFO | Delay | 27 | 0...127 |
| LFO | Waveform | 35 | Sine 0, Square 64, Random 127 – **verify** |
| DCO-1 | Waveform | 46 | Saw 0, Pulse 42, Square 85, Noise 127 |
| DCO-1 | Range | 47 | 16' 0, 8' 42, 4' 85, 2' 127 |
| DCO-1 | LFO | 26 | 0...127 |
| DCO-1 | Env | 21 | 0...127 (chart: "ENEV MOD") |
| DCO-1 | Tune | 20 | chart: "DCO-1 RANGE" (duplicate of 47), midi.guide: "DCO-1 tune"; shown as -12...+12 – **verify** |
| DCO-2 | Waveform | 61 | as DCO-1 |
| DCO-2 | Range | 62 | as DCO-1 |
| DCO-2 | Tune | 87 | chart: "COARSE 1OCT"; shown as -12...+12 – **verify** |
| DCO-2 | Fine | 56 | shown as -50...+50 – **verify** |
| DCO-2 | LFO | 25 | 0...127 |
| DCO-2 | Env | 63 | chart: "DCO-2 ENV" (midi.guide: "envelope mode") – **verify** |
| DCO | Cross Mod | 59 | Off 0, Sync 64, X-Mod 127 – **verify** |
| DCO | Env Select | 60 | Env 1, Env 1 inv, Env 2, Env 2 inv in four steps – **verify** |
| Mixer | DCO-1 / DCO-2 level | 16 / 17 | 0...127 |
| Mixer | Env | 18 | 0...127 |
| Mixer | Env Mode | 19 | Env 1 0, Env 2 127 – **verify** |
| VCF | HPF | 79 | 0...127 (may be stepped on the device) – **verify** |
| VCF | Cutoff / Resonance | 3 / 9 | 0...127 |
| VCF | LFO / Env / Key Follow | 28 / 81 / 82 | 0...127 |
| VCF | Env Select | 84 | four steps as for DCO – **verify** |
| VCA | Level | 110 | 0...127 |
| VCA | Env Select | 109 | Env 2 0, Gate 127 – **verify** |
| ENV-1 | A / D / S / R / Key Follow | 83 / 80 / 85 / 86 / 104 | 0...127 |
| ENV-2 | A / D / S / R / Key Follow | 89 / 90 / 102 / 103 / 105 | 0...127 |
| Voice | Portamento switch | 118 | Off 0, On 127 |
| Voice | Portamento time | 117 | 0...127 (CC 5 is the same parameter, receive only) |
| Voice | Voice mode | 119 | Poly 64 (default), Solo 0, Unison 127 – **verify** |
| Performance | Mod wheel, Portamento time (5), Pattern part level, Expression, Bend pitch, Hold pedal, Reverb send | 1, 5, 7, 11, 41, 64, 91 | recognized only, not part of a sound |

The JX-08 has no SysEx; CC 41 "Bend Pitch" is recognized only. The MIDI channel is set in the app (click on
"Ch n" in the sound display) and has to match the channel setting of the JX-08.
