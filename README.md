# Boutique Edit (macOS)

SwiftUI app for controlling the sound parameters of a Roland JD-08 over CoreMIDI (USB-C or DIN MIDI).

## Open and run

1. Open `BoutiqueEdit.xcodeproj` in Xcode (**Xcode 16 or newer**; the project uses synchronized folder groups).
2. Scheme `BoutiqueEdit`, destination "My Mac", ⌘R.
3. Change the bundle identifier under *Signing & Capabilities* if needed (currently `com.example.BoutiqueEdit`, signing "Sign to Run Locally").

Minimum system: macOS 26. Swift language version 5.

## Important notes on the JD-08

- The device is controlled **only via control change** per part. According to Roland, the JD-08 supports neither SysEx nor NRPN,
  so patch dump, patch query and saving over MIDI are not possible.
- The MIDI channels of part A and B (`CH.A`, `CH.B` in the device menu *COMMON > MIDI*) must match the values in the app.
  Defaults in the app: A = 1, B = 2.
- Parameters marked ⚠ have no documented value encoding in the Roland chart (switches, enums). The MIDI monitor (Window menu > Show MIDI Monitor)
  shows incoming CCs when you turn knobs on the device, which helps to work out the values.

## Sound library

Sounds are stored locally in `~/Library/Application Support/BoutiqueEdit/Library/<module>/` (e.g. `jd08`; one JSON file per bank, 8 x 8 slots,
any number of banks). A sound holds all four tones, the layer mask, the active tone and the part-level values
(controller and effects); pedals, mod wheel and expression are not part of it. The sound display in the header shows
the sound loaded last (EDIT = changed since), the arrows step through the library and a click on the name opens the
library dialog. There you search by name and tag, pick a slot in the 8 x 8 grid and save (name and tags are edited in the
side panel), load, delete or drag sounds to other slots. Loading a sound sends all of its values to the JD-08.

Tags are collected in a catalog shared by all devices (`tags.json` in the `Library` folder) that offers them as suggestions while typing.
A tag stays in the catalog when no sound uses it anymore.

## Structure

```
BoutiqueEdit.xcodeproj
BoutiqueEdit/
  App/                           App entry point, main window, sidebar
  Core/                          Shared by all devices (see Docs/ARCHITECTURE.md): AppModel, SynthModule protocol, MIDI, library, controls, displays
    MIDI/MIDIManager.swift       CoreMIDI: endpoints, sending CC/pitch bend, incoming messages
    Library/                     Sound library (banks of 8 x 8 slots, tag catalog, JSON storage), library dialog, tag views
    Controls/                    Knob, menus, switches, envelope view, boxes, layout constants
    Display/                     Sound display, MIDI monitor, connection panel
  Modules/JX08/                  Everything specific to the Roland JX-08 (first version, parameter assignment to be checked)
  Modules/JD08/                  Everything specific to the Roland JD-08
    Model/                       JD08Module and PartState (state per part, copy/send), CC table, CC constants, navigation pages
    Views/                       Editor pages: wavegenerator, filter, amplifier, LFOs, effects, controller, tone panel
Docs/
  ARCHITECTURE.md                Module structure, open seams, plan for further devices
  JD08_CC_Mapping.md             Human-readable CC table
  jd08_cc_map.json               Machine-readable CC table
  Icons/                         Source SVGs of the waveform and envelope icons (path data lives in WaveformIcon.swift)
  JX08_CC_Mapping.md             CC table of the JX-08 (first version, values to be verified)
```

### Views

Device-independent and reusable: `RotaryKnob`, `SideTitledBox`, `ParameterControls` (menu, segments, radio dot,
compact switches), `EnvelopeView` (described by an `EnvelopeSpec`),
`ToneSectionLayout` (three columns with the envelope in the middle), `LFOView`. All sizes and spacings of the editor
area are collected in `EditorLayout`.

Device-specific (JD-08 layout): `JD08CC`, `JD08ParameterMap`, the page composition in
`SectionDetailView`/`TonesPageView`/`ControllerPageView`, `WavegeneratorView`, `FilterView`, `AmpView`,
`FXView` and the header area `TonePanel` with `SoundDisplay` (device and part popovers via `ConnectionPanel`
and `PartsView`) and the library dialog `SoundLibraryView` (tag editing in `TagViews`). The window sidebar is `Sidebar`; the
`MonitorView` lives in its own window (`BoutiqueEditApp`). Another Boutique device would get its own parameter table
and CC constants and assemble its pages from the same building blocks.

CC assignment source: Roland JD-08 Reference, MIDI Implementation Chart (Part), v1.00 –
https://static.roland.com/manuals/jd-08_reference/eng/17812001.html

## Status

The app builds and runs on macOS 26. Copy Tone and "Send to JD" have not been tested extensively on the device yet.
