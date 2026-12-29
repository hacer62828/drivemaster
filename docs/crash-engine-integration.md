# Crash Engine Integration

DriveMaster's real-time structural crash simulation is being developed in the separate [DriveMaster Crash Engine](https://github.com/hacer62828/drivemaster-crash-engine) repository. The simulation core is intended to be implemented in Nexlang and compiled into a native library for each supported platform.

## Current DriveMaster state

The previous GDScript damage system has been removed from `scripts/main.gd`. This includes:
- durability and wrecked state;
- manual impact-damage calculations;
- procedural shell dents and deformation lattice;
- crumple-zone damage;
- imported BMW mesh deformation and glass breaking;
- simulated part detachment;
- damage-triggered smoke, fire, sparks and destruction;
- developer node manipulation tools and armor upgrades.

The game retains ordinary Godot collision detection and collision audio. The collision callback sends contact telemetry to `scripts/crash_engine_bridge.gd`. The bridge buffers events and attempts to load `res://bin/drivemaster_crash_engine.gdextension` when that platform-specific extension is packaged.

## Target runtime flow

1. Godot gathers vehicle/world contact data.
2. The bridge submits contact point, normal, relative velocity, body IDs and simulation time to the native extension when available.
3. The Nexlang engine advances its own fixed-step structural solver.
4. The engine returns node transforms, part states and structural events.
5. DriveMaster updates imported/procedural vehicle meshes, detached parts, audio and HUD.

## Current limitation

The bridge and extension-loading contract exist, but the native GDExtension and Nexlang solver are not built yet. Until they exist, the bridge only buffers collision telemetry. **No crash damage or deformation is currently applied.** The game should not display or claim that the Nexlang engine is active.

The C++/GDExtension layer, if used, is only a thin Godot integration adapter. It must not contain the crash solver. All structural simulation and damage calculations belong to Nexlang.

See the crash engine's [architecture](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/architecture.md), [solver specification](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/solver-spec.md), [integration API](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/integration-api.md), and [roadmap](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/roadmap.md).
