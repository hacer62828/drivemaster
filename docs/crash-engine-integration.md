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

1. Godot's force-integration callback reads reported collision contacts and impulses from `PhysicsDirectBodyState3D`.
2. The DriveMaster callback converts the contact point and relative velocity into vehicle-local coordinates; the body-local contact normal is retained.
3. The Nexlang engine consumes contacts during its fixed-step simulation.
4. The engine returns node transforms, part states and structural events.
5. DriveMaster maps snapshots to imported vehicle mesh regions and detached part nodes.

The contact data comes from Godot's reported rigid-body contact manifold. The reported contact count remains subject to each vehicle's configured `max_contacts_reported` cap; this limit and the contact impulse threshold must be profiled and tuned.

## Current limitation

The bridge and extension-loading contract exist, and a headless bridge contract test runs in CI. The native GDExtension and Nexlang solver are not built yet. Until they exist, the bridge only buffers collision telemetry. **No crash damage or deformation is currently applied.** The game must not display or claim that the Nexlang engine is active.

The versioned ABI and vehicle-definition authoring contract are in the [crash-engine repository](https://github.com/hacer62828/drivemaster-crash-engine). The Nexlang compiler must implement the systems-language features before the proposed solver source can be built.

A C++/GDExtension layer, if needed for Godot registration, is only a thin adapter. It must not contain the crash solver. All structural simulation and damage calculations belong to Nexlang.
