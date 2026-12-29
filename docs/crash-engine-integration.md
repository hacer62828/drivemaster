# Crash Engine Integration

DriveMaster's planned advanced crash simulation lives in the separate [DriveMaster Crash Engine](https://github.com/hacer62828/drivemaster-crash-engine) repository. The simulation core is intended to be implemented in Nexlang and compiled into a native library for each supported platform.

## Current vehicle implementation

The current Godot 4.3 project uses `scripts/main.gd`. Its collision callback is `_on_car_collision`, its damage routine is `_apply_car_damage`, and vehicle construction creates structural sample nodes and crumple zones. These are the migration points for the new engine.

## Target runtime flow

1. Godot gathers vehicle/world contact data.
2. A thin native adapter submits contacts and controls to the Nexlang engine.
3. The engine advances its own fixed-step structural solver.
4. The engine returns node transforms, part states and damage events.
5. DriveMaster updates the existing imported/procedural vehicle visuals, detached parts, audio and HUD.

## Important status

The Nexlang compiler and native shared-library export are not implemented yet. Therefore no real engine library or Godot adapter can currently be loaded. The current GDScript damage system remains active until the Nexlang engine is built and passes integration tests. Do not remove or bypass it prematurely.

The adapter must not run a second impact solver alongside the Nexlang engine. Once the new engine is verified, the old damage/deformation path can be disabled behind an explicit engine-enabled setting.

See the crash engine's [architecture](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/architecture.md), [integration API](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/integration-api.md), and [roadmap](https://github.com/hacer62828/drivemaster-crash-engine/blob/main/docs/roadmap.md).