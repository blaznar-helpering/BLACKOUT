# Godot implementation notes

**Status:** Early native project foundation; not yet editor- or device-tested.  
**Engine target:** Godot 4.4-compatible project, Mobile renderer.  
**Branch:** `prototype/web-first-playable`.

## Implemented in the current foundation

- Main menu with New Game, Continue, Settings, and Credits.
- Continue is disabled unless a valid versioned local save exists.
- New Game creates the initial Chapter 1 save.
- Checkpoint position is saved when returning to the menu or closing the game.
- Settings persist locally: graphics preset, look sensitivity, brightness, field of view, and invert-look.
- Graphics presets adjust frame-rate cap, camera far distance, and dynamic corridor-light count.
- A procedural first-person research-facility corridor with collision, cyan light strips, and a bulkhead.
- Keyboard movement and mouse look.
- Basic Android touch movement buttons and right-side drag-to-look.
- Pause, resume, save-and-return-to-menu.
- A GitHub Actions workflow imports and starts the project headlessly.

## Optimisation approach

Godot's renderer already performs camera view-frustum culling for 3D geometry. The game should not manually hide and show every mesh each frame. Future BLACKOUT visibility work should use built-in visibility and occlusion systems, visibility ranges/LOD, and section streaming where profiling shows a benefit. Important gameplay logic must not be disabled just because a visual object is outside the camera view.

The Mobile renderer is selected as the starting point. Static environment lighting should prefer baked lighting when suitable; dynamic lights and shadows should be limited and measured on target devices. The current greybox deliberately uses a small number of dynamic lights and disables their shadows.

## Not implemented yet

- Full grocery-store / driving / recovery-bed opening sequence.
- Final art, detailed materials, character models, creatures, animations, and audio.
- Full touch joystick/look tuning across different aspect ratios.
- Chapter objectives, interactions, puzzles, and checkpoint progression beyond the initial save.
- Full pause-menu settings panel.
- Android export templates, signed APK packaging, and device installation test.
- Profiling on low-, mid-, and high-range Android hardware.

## Verification

A successful headless CI import/startup check can catch project and script errors, but it does not prove the scene looks correct, input feels good, or performance is stable on a phone. Those checks remain outstanding until the project is opened in Godot and tested on target hardware.
