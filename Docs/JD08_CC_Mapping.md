# Roland JD-08 – CC Parameter Mapping

Source: Roland JD-08 Reference, *MIDI Implementation Chart (Part)*, version 1.00 (2021-10-13): https://static.roland.com/manuals/jd-08_reference/eng/17812001.html

## Basics

- Sound parameters are controlled **only via control change**, per part (CH.A / CH.B), over USB-C or DIN MIDI.
- **No SysEx, no NRPN** according to the chart – no patch dump, no reading back of the device state on request.
- Direction: **TX** = the device sends when a knob is moved (live feedback), **RX** = the device receives (the editor controls it).
- Raw value range 0–127; the scaling to the display values on the device is not documented in the chart.
- Column *Check*: ⚠ = the encoding of the switch/enum/range is not in the chart and has to be tested on the device.
- Program change: LSB 0, MSB 0–1, PC 0–127 (according to the chart); interpreting it as bank select is an assumption.
- The *Controller* section acts per part and is independent of the selected tone. All other sound sections act on the active tone (A-D).

## Controller

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 115 | Solo | Common | ✓ | ✓ |  | Switch off/on, values 0/127 confirmed on the device; Values: 0 = Off, 127 = On |
| 116 | Legato | Common | – | ✓ |  | Switch off/on, values 0/127 confirmed on the device; Values: 0 = Off, 127 = On |
| 119 | Unison | Common | – | ✓ |  | Switch off/on, values 0/127 confirmed on the device; Values: 0 = Off, 127 = On |
| 117 | Portamento | Common | ✓ | ✓ |  | Switch off/on, values 0/127 confirmed on the device; Values: 0 = Off, 127 = On |
| 118 | Portamento Mode | Common | – | ✓ |  | Mode Normal/Legato; values 0/127 confirmed on the device (RX only); Values: 0 = Normal, 127 = Legato |
| 5 | Portamento Time | Common | – | ✓ |  |  |
| 41 | Bender Range Up | Common | – | ✓ |  | Dropdown 0..+12 (semitones); CC 0-127 mapped linearly to 0-12 (confirmed on the device) |
| 49 | Bender Range Down | Common | – | ✓ |  | Dropdown 0..-48 (semitones); CC 0-127 mapped linearly to 0-48 (confirmed on the device) |
| 111 | Layer | Common | ✓ | ✓ |  | Layer bit mask: A=1, B=2, C=4, D=8 (confirmed on the device); in the app as layer switches |
| 112 | Active | Common | ✓ | ✓ |  | Active tone as a single bit: A=1, B=2, C=4, D=8 (confirmed on the device); in the app as tone selector |
| 1 | Modulation Wheel | Performance | ✓ | ✓ |  |  |
| 11 | Expression | Performance | – | ✓ |  |  |
| 64 | Hold Pedal | Performance | – | ✓ |  | Momentary button: 127 = on only while pressed, 0 = off on release; initial value off |
| 66 | Sostenuto Pedal | Performance | – | ✓ |  | Momentary button: 127 = on only while pressed, 0 = off on release; initial value off |
| 110 | Tone Level | Performance | – | ✓ |  | Volume of all tones of the part (stored with the part); in the app below the tone selector |

## Wavegenerator (WG)

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 72 | Waveform | Waveform | ✓ | ✓ |  | Dropdown with 108 waveforms. Waveform no. 1-108 -> CC value via an explicit table (measured on the device, e.g. no. 3 = CC 4; see waveform list). The device's TX is an encoder value (not absolute): incoming values are ignored |
| 79 | Pitch Coarse | Pitch | ✓ | ✓ |  | Display -48..+48 (97 steps); explicit step table measured on the device (CC 3 = -46, 4 = -45, 5 = -44, 7 = -43 ...; CC 64 = 0, CC 127 = +48); some CC numbers are skipped. The first two steps (-48 = CC 0, -47 = CC 1) are filled in from the pattern (ASSUMED, check on the device) |
| 80 | Pitch Fine | Pitch | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range (like Bender Range), check at the end values |
| 81 | Pitch Random | Pitch | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (like Bender Range), check at the end values |
| 82 | Pitch Key Follow | Pitch | ✓ | ✓ |  | 17 steps in %: -100 to 200; 100 % = default, +/-100 % = one octave. CC 0-127 distributed evenly over the 17 steps (ASSUMED, check the steps on the device). Initial value in the editor: 100 %; Values: 0 = −100 %, 8 = −50 %, 16 = −20 %, 24 = −10 %, 32 = −5 %, 40 = 0 %, 48 = 5 %, 56 = 10 %, 64 = 20 %, 71 = 50 %, 79 = 98 %, 87 = 99 %, 95 = 100 % (Default), 103 = 101 %, 111 = 102 %, 119 = 150 %, 127 = 200 % |
| 26 | Pitch Env Time Key Follow | Pitch Envelope | ✓ | ✓ |  | Display -10..+10; CC 0-127 mapped linearly to the display range, CC 64 = 0 (assumed like the other pitch envelope values), check at the end values |
| 27 | Pitch Env L0 | Pitch Envelope | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device) |
| 28 | Pitch Env T1 | Pitch Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 40 |
| 29 | Pitch Env L1 | Pitch Envelope | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device) |
| 30 | Pitch Env T2 | Pitch Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 40 |
| 31 | Pitch Env T3 | Pitch Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 40 |
| 35 | Pitch Env L2 | Pitch Envelope | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device); the CC number lies outside the series (35) |
| 83 | WG LFO1 Depth | Pitch Modulation | ✓ | ✓ |  | Depth of LFO1 on the wavegenerator; Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (assumed like the other WG values), check at the end values |
| 85 | WG LFO2 Depth | Pitch Modulation | ✓ | ✓ |  | Depth of LFO2 on the wavegenerator; Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (assumed like the other WG values), check at the end values |

## Filter (TVF)

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 86 | TVF Filter Mode | Filter | ✓ | ✓ |  | Enum; values observed on the device (sent); Values: 0 = Lowpass (LPF), 64 = Bandpass (BPF), 127 = Highpass (HPF) |
| 3 | TVF Cutoff | Filter | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 100 |
| 9 | TVF Resonance | Filter | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Spelled 'RESONANSE' in the chart |
| 87 | TVF Envelope Depth | Filter | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device) |
| 89 | TVF Key Follow | Filter | ✓ | ✓ |  | Dropdown, 41 steps in %: -100..0 in steps of 10, 0..150 in steps of 5; CC values confirmed on the device. Initial value (device default): 0 %; Values: 0 = −100 %, 3 = −90 %, 6 = −80 %, 10 = −70 %, 13 = −60 %, 16 = −50 %, 19 = −40 %, 22 = −30 %, 25 = −20 %, 29 = −10 %, 32 = 0 %, 35 = 5 %, 38 = 10 %, 41 = 15 %, 44 = 20 %, 48 = 25 %, 51 = 30 %, 54 = 35 %, 57 = 40 %, 60 = 45 %, 64 = 50 %, 67 = 55 %, 70 = 60 %, 73 = 65 %, 76 = 70 %, 79 = 75 %, 83 = 80 %, 86 = 85 %, 89 = 90 %, 92 = 95 %, 95 = 100 %, 98 = 105 %, 102 = 110 %, 105 = 115 %, 108 = 120 %, 111 = 125 %, 114 = 130 %, 117 = 135 %, 121 = 140 %, 124 = 145 %, 127 = 150 % |
| 46 | Filter Env Time Key Follow | Filter Envelope | ✓ | ✓ |  | Display -10..+10; CC 0-127 mapped linearly to the display range, CC 64 = 0 (measured identical to CC 26); in the app as a knob at the end of the knob row below the envelope graph |
| 47 | Filter Env T1 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 0 |
| 48 | Filter Env L1 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 100 |
| 50 | Filter Env T2 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 30 |
| 51 | Filter Env L2 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 60 |
| 52 | Filter Env T3 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 30 |
| 53 | Filter Env Sustain Level | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 60 |
| 54 | Filter Env T4 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 60 |
| 56 | Filter Env L4 | Filter Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 0; CC 56 lies between the amp envelope numbers 55 and 57 |
| 90 | TVF LFO Select | Filter Modulation | ✓ | ✓ |  | Enum; values observed on the device (sent); Values: 0 = LFO 1, 127 = LFO 2 |
| 102 | TVF LFO Depth | Filter Modulation | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (measured identical to CC 83/85) |

## Amplifier (TVA)

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 103 | TVA Level | Amplifier | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 100 |
| 104 | TVA Bias Point | Amplifier | ✓ | ✓ |  | Pitch: 64 = C4, each +/-1 is one semitone (confirmed on the device) |
| 105 | TVA Bias Level | Amplifier | ✓ | ✓ |  | Display -10..+10; CC 0-127 mapped linearly to the display range, CC 64 = 0 (default, confirmed on the device) |
| 106 | TVA Bias Direction | Amplifier | ✓ | ✓ |  | Enum; values observed on the device (sent), confirmed on the device; Values: 0 = Upper, 64 = Lower, 127 = Both |
| 55 | Amp Env Time Key Follow | Amp Envelope | ✓ | ✓ |  | Display -10..+10; CC 0-127 mapped linearly to the display range, CC 64 = 0 (like CC 26/46); in the app as a knob at the end of the knob row below the envelope graph |
| 57 | Amp Env T1 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 0 (confirmed on the device) |
| 58 | Amp Env L1 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 100 (confirmed on the device) |
| 59 | Amp Env T2 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 30 (confirmed on the device) |
| 60 | Amp Env L2 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 70 (confirmed on the device) |
| 61 | Amp Env T3 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 30 (confirmed on the device) |
| 62 | Amp Env Sustain Level | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 70 (confirmed on the device) |
| 63 | Amp Env T4 | Amp Envelope | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (value range like the filter envelope). Initial value in the editor: display 50 (confirmed on the device) |
| 107 | TVA LFO Select | Amp Modulation | ✓ | ✓ |  | Enum; values observed on the device (sent); Values: 0 = LFO 1, 127 = LFO 2 |
| 108 | TVA LFO Depth | Amp Modulation | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (measured identical to CC 102) |

## LFO 1 / LFO 2

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 19 | LFO1 Waveform | LFO1 | ✓ | ✓ |  | Enum; values observed on the device (sent); Values: 0 = Triangle, 32 = Sawtooth, 64 = Square, 95 = Sample & Hold, 127 = Random |
| 14 | LFO1 Rate | LFO1 | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 70 (CC 89) |
| 15 | LFO1 Delay | LFO1 | ✓ | ✓ |  | Display 0..100 plus Release; CC 0-126 mapped linearly to 0..100 (ASSUMED, check at the end values), CC 127 = Release (the LFO starts only when the key is released) |
| 16 | LFO1 Fade | LFO1 | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device) |
| 17 | LFO1 Offset | LFO1 | ✓ | ✓ |  | Three positions observed on the device. Initial value (device default): 0 (CC 64); Values: 0 = −, 64 = 0, 127 = + |
| 18 | LFO1 Key Trigger | LFO1 | ✓ | ✓ |  | Switch; off = 0, on = 127 (confirmed on the device). Initial value (device default): on; Values: 0 = Off, 127 = On |
| 96 | LFO1 Rate Sync | LFO1 | ✓ | ✓ |  | Switch off/on (COMMON > LFO 1.SYn). Has no effect on the device yet, disabled in the editor; Values: 0 = Off, 127 = On |
| 23 | LFO2 Waveform | LFO2 | ✓ | ✓ |  | Enum; values observed on the device; in the chart LFO2 Waveform comes BEFORE Offset (reversed for LFO1); Values: 0 = Triangle, 32 = Sawtooth, 64 = Square, 95 = Sample & Hold, 127 = Random |
| 20 | LFO2 Rate | LFO2 | ✓ | ✓ |  | Display 0..100; CC 0-127 mapped linearly to the display range (confirmed on the device). Initial value in the editor: display 70 (CC 89) |
| 21 | LFO2 Delay | LFO2 | ✓ | ✓ |  | Display 0..100 plus Release; CC 0-126 mapped linearly to 0..100 (ASSUMED, check at the end values), CC 127 = Release (the LFO starts only when the key is released) |
| 22 | LFO2 Fade | LFO2 | ✓ | ✓ |  | Display -50..+50; CC 0-127 mapped linearly to the display range, CC 64 = 0 (confirmed on the device) |
| 24 | LFO2 Offset | LFO2 | ✓ | ✓ |  | Three positions observed on the device. Initial value (device default): 0 (CC 64); Values: 0 = −, 64 = 0, 127 = + |
| 25 | LFO2 Key Trigger | LFO2 | ✓ | ✓ |  | Switch; off = 0, on = 127 (confirmed on the device). Initial value (device default): on; Values: 0 = Off, 127 = On |
| 97 | LFO2 Rate Sync | LFO2 | ✓ | ✓ |  | Switch off/on (COMMON > LFO 2.SYn). Has no effect on the device yet, disabled in the editor; Values: 0 = Off, 127 = On |

## FX B

| CC | Parameter | Group | TX | RX | Check | Note |
|---:|---|---|:-:|:-:|:-:|---|
| 12 | FX B Level | FX B | – | ✓ |  |  |
| 13 | FX B Reverb Time | FX B | – | ✓ |  |  |
| 91 | FX B Reverb Level | FX B | – | ✓ |  |  |
| 92 | FX B Delay L Level | FX B | – | ✓ |  |  |
| 93 | FX B Chorus Level | FX B | – | ✓ |  |  |
| 94 | FX B Delay C Level | FX B | – | ✓ |  |  |
| 95 | FX B Delay R Level | FX B | – | ✓ |  |  |

## Oddities in the chart

- **LFO2 has a different CC order than LFO1** (Waveform 23 before Offset 24; for LFO1 Offset 17 comes before Waveform 19).
- **Pitch Env L2 is at CC 35**, outside the other pitch envelope numbers 26–31.
- **Filter Env L4 is at CC 56**, between the amp envelope numbers 55 and 57.
- Bender Range Up/Down are at CC 41 / 49 (spread apart).
- Not used in the editor: CC 7 (general volume) and tone palette CC 68-71 (TX only). Pitch bend is not a CC message but its own MIDI message; the editor sends it at full 14-bit resolution (0-16383, center 8192) and springs back on release.
- Unassigned in the chart, among others: CC 84 and 88 as well as 98–101. The chart has no CCs for effect types, patch names or saving.
- The chart lists **no delay/chorus/reverb types or effect A parameters**; only the FX B levels (CC 12, 13, 91–95).
- Number of documented CCs: **80** (of which 0 are TX only, 17 are RX only).

## Waveform list (CC 72)

Explicit mapping of waveform -> CC (measured on the device), e.g. no. 1 = CC 1, no. 2 = CC 2, no. 3 = CC 4, no. 4 = CC 5. When turned, the device sends encoder values, not absolute ones.

| No. | CC | Name | | No. | CC | Name | | No. | CC | Name |
|---:|---:|---|---|---:|---:|---|---|---:|---:|---|
| 1 | 1 | Syn Saw 1 | | 37 | 44 | Funk Bass2 | | 73 | 86 | Clear Keys |
| 2 | 2 | Syn Saw 2 | | 38 | 45 | ST Sust | | 74 | 87 | EP Distone |
| 3 | 4 | FAT Saw | | 39 | 46 | Harp Harm | | 75 | 88 | Flute Push |
| 4 | 5 | FAT Square | | 40 | 47 | Full Organ | | 76 | 89 | Shami |
| 5 | 6 | Syn Pulse1 | | 41 | 48 | Full Draw | | 77 | 91 | Wood Crak |
| 6 | 7 | Syn Pulse2 | | 42 | 49 | Doo | | 78 | 92 | Klmba Atk |
| 7 | 8 | Syn Pulse3 | | 43 | 51 | ZZZ Vox | | 79 | 93 | Block |
| 8 | 9 | Syn Pulse4 | | 44 | 52 | Org Vox | | 80 | 94 | Org Atk 1 |
| 9 | 11 | Syn Pulse5 | | 45 | 53 | Male Vox | | 81 | 95 | Org Atk 2 |
| 10 | 12 | Pulse Mod | | 46 | 54 | Kalimba | | 82 | 96 | Cowbell |
| 11 | 13 | Triangle | | 47 | 55 | Xylo | | 83 | 98 | Sm Metal |
| 12 | 14 | Syn Sine | | 48 | 56 | Marim Wave | | 84 | 99 | StrikePole |
| 13 | 15 | Soft Pad | | 49 | 58 | Log Drum | | 85 | 100 | Pizz |
| 14 | 16 | Wire Str | | 50 | 59 | AgogoBells | | 86 | 101 | Switch |
| 15 | 18 | MIDI Clav | | 51 | 60 | Bottle Hit | | 87 | 102 | Tuba Slap |
| 16 | 19 | Spark Vox1 | | 52 | 61 | Gamelan 1 | | 88 | 103 | Plink |
| 17 | 20 | Spark Vox2 | | 53 | 62 | Gamelan 2 | | 89 | 105 | Plunk |
| 18 | 21 | Syn Sax | | 54 | 64 | Gamelan 3 | | 90 | 106 | EP Atk |
| 19 | 22 | Clav Wave | | 55 | 65 | Tabla | | 91 | 107 | TVF_Trig |
| 20 | 24 | Cello Wave | | 56 | 66 | Pole lp | | 92 | 108 | Flute Tone |
| 21 | 25 | BrightDigi | | 57 | 67 | Pluck Harp | | 93 | 109 | Pan Pipe |
| 22 | 26 | Cutters | | 58 | 68 | Nylon Str | | 94 | 111 | BottleBlow |
| 23 | 27 | Syn Bass | | 59 | 69 | Hooky | | 95 | 112 | Shaku Atk |
| 24 | 28 | Rad Hose | | 60 | 71 | Muters | | 96 | 113 | FlugelWave |
| 25 | 29 | Vocal Wave | | 61 | 72 | Klack Wave | | 97 | 114 | French |
| 26 | 31 | Wally Wave | | 62 | 73 | Crystal | | 98 | 115 | WhiteNoise |
| 27 | 32 | Brusky lp | | 63 | 74 | Digi Bell | | 99 | 116 | Pink Noise |
| 28 | 33 | Digiwave | | 64 | 75 | FingerBell | | 100 | 118 | Pitch Wind |
| 29 | 34 | Can Wave 1 | | 65 | 76 | Digi Chime | | 101 | 119 | Vox Noise1 |
| 30 | 35 | Can Wave 2 | | 66 | 78 | Bell Wave | | 102 | 120 | Vox Noise2 |
| 31 | 36 | EML 5th | | 67 | 79 | Org Bell | | 103 | 121 | CrunchWind |
| 32 | 38 | Wave Scan | | 68 | 80 | Scrape Gut | | 104 | 122 | ThroatWind |
| 33 | 39 | Nasty | | 69 | 81 | ST Atk | | 105 | 123 | Metal Wind |
| 34 | 40 | Wave Table | | 70 | 82 | Hellow Bs | | 106 | 125 | Windago |
| 35 | 41 | Fine Wine | | 71 | 83 | Piano Atk | | 107 | 126 | Anklungs |
| 36 | 42 | Funk Bass1 | | 72 | 85 | EP Hard | | 108 | 127 | Wind Chime |
