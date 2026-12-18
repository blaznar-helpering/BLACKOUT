# BLACKOUT — Technical Plan

**Engine status:** Not selected.  
**Target platforms:** PC and Android.  
**Perspective:** First-person.  
**Campaign structure:** Linear chapters.

This plan records requirements without locking the project to an engine prematurely.

## Main menu, saves, and settings

See [Main Menu, Saves, and Settings](MENU_SAVE_SETTINGS.md) for the full specification covering Continue, New Game, credits, save import, checkpoint autosaves, mobile-recommended graphics, controls, audio, and accessibility.

## Core systems

### Player
- First-person camera and movement.
- Keyboard/mouse support on PC.
- Touchscreen movement, camera look, and interaction on Android.
- Configurable sensitivity and control settings.
- Clear interaction prompts and accessibility options.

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

1. Select the engine and confirm the available development device/toolchain.
2. Create a minimal cross-platform first-person prototype.
3. Verify PC and Android input separately.
4. Build a small facility greybox for Chapter 1.
5. Add one system at a time and test before expanding.
6. Profile performance on target hardware.
7. Keep story content and technical implementation separated where practical.

## Quality gates

Do not mark a feature complete unless it has been implemented and tested. Record:
- What was changed.
- Which platform was tested.
- Device/runtime details when available.
- Known issues and untested behavior.

## Current limitation

The repository currently contains documentation only. Engine-specific source code, project files, and builds must wait until an engine is selected.
