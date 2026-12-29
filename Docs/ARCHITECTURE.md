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
| `soundStores` | `ParameterStore`s that can hold a loaded library sound (one per part) |
| `handleControlChange`, `handlePitchBend` | Incoming MIDI of the device; returns the line for the MIDI monitor |
| `loadSound`, `saveSound`, `stepSound`, `sendAllValues` | Sound handling for the active part (sound display and library dialog) |

The JD-08 is the only implementation so far: `JD08Module` (state of both parts, staggered sending) with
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
4. Second module: JX-08.
