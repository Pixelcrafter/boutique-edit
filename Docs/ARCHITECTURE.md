# Architecture: shared core and device modules

Boutique Edit is meant to host editors for several synthesizers. Modules are built in (no downloading
of code); a module is switched on in the app. Next planned device: Roland JX-08. Later devices
with SysEx (for example Oberheim Matrix 1000) must not be ruled out by the structure.

## Folders

| Folder | Purpose |
| --- | --- |
| `App/` | App entry point, main window, sidebar (module list) |
| `Core/` | Shared: MIDI connection, sound library with tag catalog, controls with the common look, sound display, monitor |
| `Modules/<Device>/` | Everything specific to one device: parameter table, state, editor pages |

`Core/` must not know any device. `Modules/<Device>/` may use `Core/`, never another module.

## The module interface

`Core/Modules/SynthModule.swift` is the protocol a device module implements. The app (`AppModel`) only knows
modules through it: it creates them at start (`BoutiqueEditApp` passes the list), shows the editor of the active one
and routes incoming MIDI to it.

| Part of the interface | Purpose |
| --- | --- |
| `id`, `name`, `shortName`, `midiPortName` | Sidebar, title bar of the sound display, recognizing the device in the MIDI ports |
| `makeEditor()` | The whole editor: header area (with the shared `SoundDisplay`) and pages |
| `partTitle`, `makePartSettings()` | Optional part selection in the sound display (nil: device without parts) |
| `library` | The `SoundLibrary` of the module (own banks; tags come from the shared `TagCatalog`) |
| `soundStores`, `activeStore` | `ParameterStore`s that can hold a loaded library sound (one per part); the store of the active part |
| `handleControlChange`, `handlePitchBend` | Incoming MIDI of the device; returns the line for the MIDI monitor |
| `sendLoadedSound()`, `sendAllValues()` | What is sent to the device after loading a sound, and "send all" |
| `loadSound`, `saveSound`, `stepSound` | Sound handling for the active part (sound display and library dialog). Default implementations in `Core/Modules/SynthModule.swift`, working on `activeStore` |

What a module's store (`ParameterStore` subclass) provides for this: `soundJSON()` / `applySoundJSON(_:)` (its own
sound format as opaque `JSONValue`; `isModified` follows from them) and the values of the controls.

## Shared code and module code

| In `Core` (all modules) | In `Modules/<Device>` (per module) |
| --- | --- |
| Controls (knobs, radios, switches, `EnvelopeView` with `EnvelopeSpec`), icons, layout constants | Parameter table and CC numbers, which controls are placed where (editor views, `EnvelopeSpec`s) |
| `ParameterDefinition` (incl. initial values), `ParameterStore` (sending state, modified state) | The module's store: how values are kept (e.g. per tone) and the sound format |
| Sound library, tags, sound display, library dialog; loading, saving, stepping | What is sent after loading a sound and in what order and timing (`pause`) |
| `MIDIManager` incl. staggered sending (`sendStaggered`), MIDI monitor and its line format | Handling of incoming MIDI (what changes in the state) |

Implementations: `JD08Module` and `JX08Module` (the latter has a single part, shows the MIDI channel instead of a part and has no tones). For the JD-08: `JD08Module` (state of both parts, staggered sending) with
`PartState` as its `ParameterStore`. The controls and the sound display come from `Core`; the rest of the header
area (tone selection, switches, portamento, page buttons) belongs to the module (`TonePanel`).

## Open seams

`bash tools/check-core-deps.sh` counts references from `Core/` to the JD-08 module (currently 0). What is still
JD-08 shaped without being named so:

| Seam | Where | Planned solution |
| --- | --- | --- |
| `ParameterDefinition` has CC specific fields (CC number, `requiresCC`) | `Core/Controls/ParameterDefinition.swift` | Fine for CC devices; a SysEx module (Matrix 1000) needs its own key type instead of the CC number |
| Sound display is shared, color per module is not yet configurable | `SoundDisplay` | Optional color from the module |

## Requirements for the module interface (from planned devices)

- CC devices (JD-08, JX-08): the app keeps the state itself, values are sent as CC.
- SysEx devices (Matrix 1000): state can also be read from or dumped by the device; the module decides
  how values are transmitted. The interface must therefore not assume "one parameter = one CC".
- Sounds are opaque data for the library (`JSONValue`; banks carry the module ID and a format version); only the module
  can interpret them.
- The tag catalog is shared by all modules, banks are separate per module.

## Next steps

1. ~~Decouple the controls from the JD-08 table.~~
2. ~~`SynthModule` protocol with the JD-08 as the only implementation.~~
3. ~~Library per module (own folder, sounds as opaque JSON, shared tag catalog).~~
4. ~~Second module: JX-08~~ (first version in `Modules/JX08/`; value assignments in `Docs/JX08_CC_Mapping.md` still to be checked on the device).
5. Per-module color of the sound display; tag management; SysEx module (Matrix 1000).
