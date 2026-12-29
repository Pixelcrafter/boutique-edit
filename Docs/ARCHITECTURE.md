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

## Open seams (state of the first split)

The files are sorted, but the code is not decoupled yet. `bash tools/check-core-deps.sh` counts the
references from `Core/` to the JD-08 module; the goal is 0.

| Seam | Where | Planned solution |
| --- | --- | --- |
| ~~Controls look up the JD-08 table and use `PartState`~~ | done: controls use `ParameterStore` (definitions, values, `commit`) and `ParameterDefinition`; `PartState` is the JD-08 subclass | - |
| ~~Envelope presets with JD-08 CC numbers~~ | done: moved to `Modules/JD08/Views/JD08Envelopes.swift` | - |
| `AppModel` mixes core (MIDI, library, monitor) and JD-08 state (parts, tones, layers, send order) | `Modules/JD08/Model/AppModel*.swift` | Split into a generic app model and a module state behind a `SynthModule` protocol |
| Device name and part list in the header | `SoundDisplay`, `Sidebar` | Taken from the active module; the sound display stays (nearly) identical for all modules, possibly with its own color per module; the part selector is optional |
| Device detection by the name "JD-08" | `MIDIManager` | Module provides the name pattern of its MIDI ports |
| Library stores CC values without device | `SoundLibrary` | `moduleID` and schema version in every sound, banks stored per module (migration of existing banks) |

## Requirements for the module interface (from planned devices)

- CC devices (JD-08, JX-08): the app keeps the state itself, values are sent as CC.
- SysEx devices (Matrix 1000): state can also be read from or dumped by the device; the module decides
  how values are transmitted. The interface must therefore not assume "one parameter = one CC".
- Sounds are opaque data for the library (`Data` plus module ID and schema version); only the module
  can interpret them.
- The tag catalog is shared by all modules, banks are separate per module.

## Next steps

1. ~~Decouple the controls from the JD-08 table.~~
2. Introduce the `SynthModule` protocol with the JD-08 as the only implementation, without behavior change
   (including the header: sound display shared, the other header elements per module).
3. Library per module (with migration).
4. Second module: JX-08.
