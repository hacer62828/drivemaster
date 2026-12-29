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

The game retains ordinary Godot rigid-body collision response and crash audio. Its collision callback sends coarse telemetry to `scripts/crash_engine_bridge.gd`. The bridge assigns contact IDs, keeps a bounded diagnostic queue, exposes counters and attempts to load `res://bin/drivemaster_crash_engine.gdextension` when a platform-specific extension is packaged.

## Target runtime flow

1. Godot collects collision telemetry.
2. The production adapter converts real contact-manifold data into the versioned engine contact format and vehicle-local coordinates.
3. The Nexlang engine consumes contacts during its fixed-step simulation.
4. The engine returns node transforms, part states and structural events.
5. DriveMaster maps snapshots to imported vehicle mesh regions and detached part nodes.

The current Godot callback only estimates the contact point from the midpoint of the two body origins and uses relative velocity as a provisional normal direction. It is not yet a production narrow-phase contact collector.

## Current limitation

The bridge and extension-loading contract exist, and a headless bridge contract test runs in CI. The native GDExtension and Nexlang solver are not built yet. Until they exist, the bridge only buffers collision telemetry. **No crash damage or deformation is currently applied.** The game must not display or claim that the Nexlang engine is active.

The versioned ABI and vehicle-definition authoring contract are in the [crash-engine repository](https://github.com/hacer62828/drivemaster-crash-engine). The Nexlang compiler must implement the systems-language features before the proposed solver source can be built.

A C++/GDExtension layer, if needed for Godot registration, is only a thin adapter. It must not contain the crash solver. All structural simulation and damage calculations belong to Nexlang.
