# DriveMaster

A mobile-first 3D driving, racing and demolition prototype built in Godot 4.3. The project is intentionally unbranded for now.

## Current prototype
- 3D dirt arena with perimeter barriers and concrete obstacles
- Player car with keyboard and touch driving controls
- Five AI opponents that pursue the player
- Collision detection and crash-audio feedback; deformation is temporarily disabled pending the Nexlang engine
- Follow camera and mobile HUD
- Android APK build workflow through GitHub Actions

## Placeholder vehicle models

Vehicle models currently use procedural Godot meshes so development can continue without Blender:
- Chunky, low-poly cartoon-style body shell with separate bonnet, cabin, and rear deck pieces
- Blue-tinted transparent window panes
- Simple cabin interior with seats, dashboard, animated steering wheel, and three pedals
- Four separate wheel assemblies; front wheels steer and all wheels spin based on vehicle speed
- Switchable high-intensity player headlights using the in-game LIGHTS button or the L key
- Toggleable chase and cockpit camera views
- Synthesized engine loops that rise in pitch with speed, crash effects, and an original looping piano soundtrack
- Updated dark graphite and green-accent interface theme

These are temporary procedural models intended to be replaced or refined when custom Blender assets are available.

## City environment

The updated procedural city adds lit storefronts, roof structures, windows on all building faces, two-direction road markings and street lamps placed along sidewalks.

The free-drive mode loads the original New York City GLB from the `new-york-city` GitHub Release. The Android build workflow downloads the release ZIP, extracts its single GLB, imports it as `assets/environment/city.glb`, and validates its meshes, bounds and collision geometry before exporting. Any traffic animations included in the model are started automatically. If the release asset is missing or invalid, the game falls back to the legacy generated city.

## Developer lab

The main menu includes a persistent **Developer Mode** switch. When enabled, it opens a Developer Lab with:
- Quest 2, Quest 3, and Quest 3S visual preview presets
- A two-eye 3D cockpit mock-up rendered locally on the current screen
- Optional touch-based head-look simulation, floating HUD, comfort vignette, controller markers, pointer reticle, and local FPS overlay

The Quest preview is a visual development aid only. It does not connect OpenXR, reproduce exact headset optics, or validate real headset performance/tracking. Those checks require a compatible headset and a future OpenXR build. Developer preferences are stored in the local progress configuration.

## Build
Open the project with Godot 4.3 and use the **Android**, **Windows Desktop**, or **Linux/X11** export preset. The GitHub Actions workflow validates the project, restores the required release assets, and exports all three builds. Each platform build is uploaded as its own GitHub Actions artifact, so users can download only the Android, Windows, or Linux package they need. All three are also published as separate downloadable assets on a GitHub Release. Windows and Linux builds are currently 64-bit desktop exports. The Android APK is a standard Android build; a separate OpenXR integration and Quest-specific configuration are still required before DriveMaster can run as a true VR game on Meta Quest. The Developer Lab includes selectable 30, 60, 90, and 128 FPS caps, a live runtime FPS reading, 3D render-scale controls, and a fullscreen toggle. Actual FPS depends on device performance and display/runtime limits.

## Reference research
The following public pages/videos were reviewed for high-level visual and feature reference. They are references, not bundled game assets:
- Google Play listing: https://play.google.com/store/apps/details?id=com.BeerMoneyGames.Demolition2
- CrazyGames screenshots/game page: https://www.crazygames.com/game/demolition-derby-2
- IndieDB image gallery: https://www.indiedb.com/games/demolition-derby-2/images
- ModDB image gallery: https://www.moddb.com/games/demolition-derby-2/images
- IGCD vehicle gallery: https://www.igcd.net/game.php?id=100001650
- Gameplay video (all tracks): https://www.youtube.com/watch?v=kXO_cf7tn5E
- Android gameplay: https://www.youtube.com/watch?v=JC-03k5GnJg
- Recent gameplay: https://www.youtube.com/watch?v=rmlnCyt_26Q

This is an independent prototype and does not include proprietary source code or extracted assets from Demolition Derby 2.


## Crash physics engine

The advanced crash simulation is being developed in the separate [DriveMaster Crash Engine](https://github.com/hacer62828/drivemaster-crash-engine) repository, with its simulation core planned in Nexlang. See [the integration plan](docs/crash-engine-integration.md). The previous GDScript durability, deformation, glass-break, detachment, smoke/fire and wrecking systems have been removed. DriveMaster currently records collision telemetry through a temporary bridge; no crash damage is applied until the Nexlang engine is available.
