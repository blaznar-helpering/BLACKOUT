# Godot implementation notes

**Status:** Early native project foundation; not yet editor- or device-tested.
**Engine target:** Godot 4.4-compatible project, Mobile renderer.
**Branch:** `prototype/web-first-playable`.

## Implemented in the current foundation

- Main menu with New Game, Continue, Settings, and Credits.
- Continue is enabled only when a supported local save exists.
- Version 2 local save data, with backwards loading for version 1 saves.
- Save data structure for chapter, checkpoint, player position, world flags, inventory quantities, objective states, and play time.
- Autosave every 20 seconds while playing, plus save on app pause, close request, and return to menu.
- Settings persist locally: graphics preset, look sensitivity, brightness, field of view, render distance, and invert-look.
- Four graphics presets: Battery Saver, Balanced, High, and Ultra. Ultra increases visible distance, uses more corridor lights, enables directional shadows, and targets 60 FPS.
- A procedural first-person research-facility corridor with collision, cyan light strips, and a bulkhead.
- Keyboard movement and mouse look.
- Basic Android touch movement buttons and right-side drag-to-look.
- Pause, resume, save-and-return-to-menu.

## Graphics and performance

The Mobile renderer is selected for Android. Ultra is an optional highest-quality preset, not a promise of stable 60 FPS on every phone. Battery Saver and Balanced remain available for devices that need lower load. Static environment lighting should prefer baked lighting where suitable; dynamic lights and shadows should be limited and measured on target devices.

Godot performs camera view-frustum culling for 3D geometry. Future BLACKOUT visibility work should use built-in visibility and occlusion systems, visibility ranges/LOD, and section streaming where profiling shows a benefit. Important gameplay logic must not be disabled just because a visual object is outside the camera view.

## Save data and limitations

Save files are stored locally in the app's private storage. They survive normal app restarts and app updates that preserve app data, but uninstalling the app or clearing its storage can remove them. Cloud backup, multiple save slots, and export/import are not implemented yet. The world-state, inventory, and objective fields are now available for future gameplay systems to write into.

## Not implemented yet

- Full grocery-store / driving / recovery-bed opening sequence.
- Final art, detailed materials, character models, creatures, animations, and audio.
- Chapter objectives, interactions, puzzles, and checkpoint progression beyond the initial save.
- Full pause-menu settings panel.
- Successful Android export and physical device installation test.
- Profiling on low-, mid-, and high-range Android hardware.

## Verification

A successful headless CI import/startup check can catch project and script errors, but it does not prove the scene looks correct, input feels good, or performance is stable on a phone. Those checks remain outstanding until the project is opened in Godot and tested on target hardware.
