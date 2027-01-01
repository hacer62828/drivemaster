# Crash Engine Integration

DriveMaster now has an experimental in-game integration path for the separate [DriveMaster Crash Engine](https://github.com/hacer62828/drivemaster-crash-engine). The solver source is NexLang (.nexl). Godot uses a thin GDExtension adapter for packed-buffer interop; it does not contain a second physics solver.

## Current implementation

- scripts/vehicle_model_importer.gd normalizes imported models and generates root-local canonical vertex buffers.
- scripts/vehicle_crash_simulation.gd creates a structural definition for each vehicle, runs a 60 Hz fixed-step loop and maps solver output back to the render meshes.
- scripts/main.gd attaches the component to game vehicles, forwards vehicle-local contacts from the existing force-integration callback and forwards steering input.
- native/gdextension contains the Godot 4.3 GDExtension that calls the NexLang shared library.
- The NexLang engine generates the 67-node/192-record base structure, solves the beam/suspension/anti-roll/contact response, and adds one anchor node plus one breakable beam for each classified mesh part.

The Linux x86-64 native integration workflow builds the compiler, shared engine library and debug/release GDExtension, then calls the extension from headless Godot.

## Model formats

GLB/glTF are loaded through Godot's glTF API. OBJ, ASCII/binary STL and ASCII/binary little-endian PLY are handled by DriveMaster parsers. FBX/DAE/BLEND use the Godot editor import pipeline and must be imported to a PackedScene or Mesh before runtime.

## Vehicle data path

1. Collect and transform mesh surface vertices into root-local coordinates.
2. Infer canonical width, height and length axes from model bounds.
3. Generate the 67-node chassis/hub structure and 192 base beam/suspension/anti-roll records in NexLang.
4. Classify separate wheel/glass/door/bumper/panel mesh groups and pass their canonical centers and five-value material profiles to dme_attach_parts_f32.
5. Store attachment node and beam indices in each mesh binding.
6. Feed deduplicated contact records to the NexLang world step; apply tire-contact friction, suspension/anti-roll response, beam damage, breakage and per-part attachment failure.
7. Deform mesh vertices from the node influence map and hand detached parts to separate rigid bodies.

Each bufferval is a borrowed pointer-plus-length span. Godot retains the PackedByteArray values for the call duration. NexLang validates the declared span before reading/writing; the engine does not retain those pointers.

## Known limitations

The base structure is a generic bounding-box lattice rather than a topology-aware chassis. Part profiles are category defaults and are not calibrated per model. The wheel system has spring-damper links, front/rear anti-roll coupling and hub-following contact spheres, but lacks full tire, drivetrain and steering-rack simulation. The mesh collision hull is not deformed, contact IDs are only merged spatially within one pending fixed-step buffer, and the previous Godot rigid-body impact response remains active pending a single-authority response design. Linux x86-64 is the only verified native target; Windows and Android/Quest builds remain outstanding.
