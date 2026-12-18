# BLACKOUT — Technical Plan

**Primary prototype runtime:** Browser-based 3D using Three.js.  
**Target platforms:** PC and Android.  
**Perspective:** First-person.  
**Campaign structure:** Linear chapters.

The current development route is a browser prototype so the project can be built and tried without requiring a desktop game editor on the owner's Android device. This is a pragmatic first playable route, not a claim that browser rendering already equals the intended final visual target. A future native packaging/build route can be evaluated after the prototype is proven.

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

1. Maintain the browser-based 3D prototype in the dedicated development branch.
2. Verify the current vertical slice in desktop and Android browsers.
3. Build a small facility greybox for Chapter 1.
4. Add one system at a time and test before expanding.
5. Profile performance on target hardware.
6. Keep story content and technical implementation separated where practical.
7. Evaluate native packaging only after browser prototype requirements and limitations are understood.

## Quality gates

Do not mark a feature complete unless it has been implemented and tested. Record:
- What was changed.
- Which platform was tested.
- Device/runtime details when available.
- Known issues and untested behavior.

## Current implementation status

The first browser-based Chapter 1 slice is in `web/index.html` on branch `prototype/web-first-playable`. It is a greybox implementation using procedural primitive geometry and a Three.js CDN module. It has not yet been verified on the user's Android device. See [WEB_PROTOTYPE.md](WEB_PROTOTYPE.md) for controls, setup, deployment, and limitations.
