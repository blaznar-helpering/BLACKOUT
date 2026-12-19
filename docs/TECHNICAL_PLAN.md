# BLACKOUT — Technical Plan

**Primary game engine:** Godot 4, Mobile renderer.  
**Secondary prototype:** Three.js browser build in `web/`.  
**Target platforms:** Android first, then PC.  
**Perspective:** First-person.  
**Campaign structure:** Linear chapters.

The native Godot project now lives in `godot/`. The browser prototype remains available as a separate reference while the native game is developed. The first Godot milestone focuses on reliable menus, local saves, settings, first-person movement, and a small mobile-friendly facility greybox. See [Godot implementation notes](GODOT_IMPLEMENTATION.md).

## Main menu, saves, and settings

See [Main Menu, Saves, and Settings](MENU_SAVE_SETTINGS.md) for the full design specification covering Continue, New Game, credits, save import, checkpoint autosaves, mobile-recommended graphics, controls, audio, and accessibility.

## Core systems

### Player
- First-person camera and movement.
- Keyboard/mouse support on PC browsers.
- Touchscreen movement, camera look, and interaction on Android browsers.
- Configurable look sensitivity and control settings.
- Clear interaction prompts.

### Chapter and mission flow
- Chapter loading and transitions.
- Objective and mission state.
- Scripted story events and cinematic sequences.
- Trigger volumes and interactable objects.

### World streaming and performance
- Divide large environments into manageable sections.
- Load nearby/needed sections and unload distant/unneeded sections.
- Avoid expensive always-active systems when an area is not in use.
- Use level-of-detail, visibility culling, texture budgets, and mobile-specific quality settings where supported.
- Profile on real target hardware; do not assume desktop performance represents Android performance.

### Save system
- Autosave at sensible intervals (initial planning target: every 120 seconds).
- Save at important checkpoints and after major progression events.
- Store chapter, objective, puzzle, and relevant story-clue progress.
- Validate save data and handle interrupted saves safely.
- Current prototype saves locally in browser storage only; this is not cloud sync or an importable world file.

### Audio and presentation
- Ambient sound layers.
- Directional sound cues where supported.
- Music and cinematic audio transitions.
- Subtitles/captions for dialogue and important audio information.
- Separate volume controls for music, ambience, effects, and dialogue.

### AI and physics
- Threat and enemy behavior should be modular.
- Use simple, stable behavior when enemies are outside the active gameplay area.
- Keep physics interactions purposeful and budgeted for Android.

## Engineering workflow

1. Maintain the native Godot project in `godot/` on the dedicated development branch.
2. Keep the Three.js browser prototype as a reference until the native slice is verified.
3. Build and test Chapter 1 in small playable milestones.
4. Add one system at a time and run the headless Godot validation workflow.
5. Profile performance on real target Android hardware before raising visual settings.
6. Keep story content and technical implementation separated where practical.
7. Add Android export templates, signing, and APK packaging after the Godot project is verified in the editor.

## Quality gates

Do not mark a feature complete unless it has been implemented and tested. Record:
- What was changed.
- Which platform was tested.
- Device/runtime details when available.
- Known issues and untested behavior.

## Current implementation status

The native Godot foundation is in `godot/` on branch `prototype/web-first-playable`. It contains working menu/save/settings scripts and a procedural first-person facility greybox. Automated headless validation is configured, but no Godot Editor visual test or physical Android test has been completed yet. The earlier browser slice remains in `web/index.html`; see [WEB_PROTOTYPE.md](WEB_PROTOTYPE.md) for its separate status.
