# Automatic vehicle import and NexLang deformation

## Supported model formats

| Format | Import path | Details |
|---|---|---|
| GLB / glTF | Godot GLTFDocument | Runtime scene loading |
| OBJ | DriveMaster parser | Vertex/face records, negative indices and polygon triangulation |
| STL | DriveMaster parser | ASCII and binary triangle files |
| PLY | DriveMaster parser | ASCII and binary little-endian scalar vertices and face index lists |
| FBX | Godot editor import pipeline | Imported PackedScene or Mesh |
| DAE | Godot editor import pipeline | Imported PackedScene or Mesh |
| BLEND | Godot/Blender editor import pipeline | Requires an imported PackedScene or Mesh resource |

OBJ material-library reconstruction is not part of the custom parser. PLY big-endian files and uncommon face-property layouts are not supported. FBX, DAE and BLEND must be imported by the Godot editor before runtime loading.

## Automatic geometry and structure

The importer traverses the supplied vehicle hierarchy, combines transforms, extracts mesh surface vertices into a common root-local vertex buffer and infers canonical axes from the model's dimensions. The longest dimension is treated as length, the shortest as height and the remaining dimension as width. Deformation offsets are mapped back to the original mesh coordinate space.

The NexLang auto-rig creates:
- 63 chassis nodes arranged as a seven-section, three-wide, three-high lattice;
- four additional wheel-hub nodes;
- 186 longitudinal, lateral, vertical and diagonal chassis beams;
- four spring-damper suspension links;
- two front/rear anti-roll links coupling left/right hubs;
- four nearest-node normalized influence weights for every visible vertex.

This is a geometry-derived baseline and does not require a separate vehicle physics script.

## Part classification and attachments

Separate MeshInstance3D objects are classified by node/material names as wheel, glass, door, bumper or panel. Wheel geometry can also be detected by aspect ratio and location when its name is generic.

The importer emits one canonical center and a five-value profile for each classified part. The GDExtension forwards these buffers to NexLang dme_attach_parts_f32, which adds:
- one structural node at each part center;
- one breakable beam connecting it to the nearest chassis/hub node;
- stiffness, yield strain, break strain, damage rate and inverse-mass defaults for that part type.

The per-vehicle component stores each part's exact attachment node and beam indices. The NexLang solver updates those beams like the rest of the structure. When an attachment breaks, DriveMaster detaches that mesh to a separate RigidBody3D with a basic collision shape. Reset reattaches the mesh to its original parent and restores node/beam buffers.

These are default heuristic profiles, not measured physical values for a specific model. A monolithic body mesh cannot be separated into doors/glass/panels automatically unless the source model contains separate mesh objects or useful names/material groups.

## In-game flow

1. scripts/main.gd creates the normal game vehicle and attaches DriveMasterVehicleCrashSimulation.
2. The importer gathers model geometry and creates part center/profile buffers.
3. The GDExtension calls NexLang to generate the chassis structure and part attachments.
4. The component runs one world step per 1/60-second simulation tick, with bounded catch-up.
5. The existing Godot contact callback forwards vehicle-local contact point, normal, relative velocity and impulse estimate. Near-identical reports with the same normal are merged within each fixed-step contact buffer.
6. NexLang applies normal and tangential contact impulses, spring-damper suspension, front/rear anti-roll coupling, beam constraints, damage and break states.
7. DriveMaster maps structural-node displacements back to mesh vertices, updates wheel visuals/contact shapes, and detaches broken parts.

The parent RigidBody3D remains responsible for whole-vehicle movement and gravity. Internal structural nodes are in vehicle-local canonical space and are not given a second gravity integration.

## Verification

GitHub Actions includes:
- headless Godot importer tests for OBJ, ASCII/binary STL, ASCII/binary PLY, axis inference, normalized vertex buffers, normals, wheel steering and part detachment/restoration;
- NexLang native tests for the ABI, 67-node/192-record auto-rig, spring-damper suspension, contact friction and material-profiled part attachment beams;
- a Linux Godot GDExtension build/test that calls auto-rig, part attachment and fixed-step functions from headless Godot.

The importer test does not require a native engine binary. The native bridge test builds the extension and the NexLang shared library itself.

## Remaining limitations

This prototype is not BeamNG-equivalent. The structural lattice is based on bounding-box dimensions rather than model topology, and it may not follow actual frame rails. The wheel system has hub nodes, spring-damper links, visual spin/steering and hub-following contact spheres, but not a full tire-ground solver, tire friction model, drivetrain or steering-rack simulation. Collision shapes do not deform with the visual mesh. Material strengths are heuristic defaults; per-vehicle structural authoring/validation is still needed. Contact-ID deduplication, stable simulation snapshots/events, long-duration stress testing and single-authority chassis-impact response are also outstanding.

The native shared library and GDExtension currently have Linux x86-64 CI coverage. Windows, Android and Quest builds need separate compiler/NDK/GDExtension targets.
