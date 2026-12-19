# BLACKOUT — Browser Prototype

**Prototype branch:** `prototype/web-first-playable`  
**Runtime:** Browser-based 3D using Three.js (ES modules from jsDelivr CDN).  
**Status:** Initial playable-slice implementation committed; JavaScript/HTML validation runs in GitHub Actions. Not yet runtime-tested on target devices.

## Why this route

The project owner currently has Android only and cannot access a desktop editor. This prototype avoids requiring Unity or Unreal Editor on the owner's device. The browser renders the 3D scene, while source files are maintained in GitHub. GitHub Actions can validate the source and package the static site as an artifact. GitHub Pages can host the prototype after Pages is enabled for the repository and the deployment workflow succeeds.

This is a practical prototype route, not a claim that a browser build already matches the final visual target or replaces a future native PC/Android production pipeline.

## Current playable slice

- Main menu with New Game, Continue, Settings, and Credits.
- A short non-graphic opening prologue: late-night grocery trip, midnight drive, collision with a drunk/reckless truck driver, and fade to black.
- A first-person wake-up point in a researcher recovery bay inside the facility, with a medical bed and monitor props.
- The protagonist is established as a scientist already employed at the facility; the unexplained transition after the collision remains a mystery.
- A first-person research-facility corridor.
- Keyboard movement and mouse look on desktop browsers.
- Touch joystick, drag-to-look, Run, and Use controls on touch devices.
- A staff photograph clue with a deliberately unexplained detail.
- A security terminal that unlocks a bulkhead.
- A checkpoint trigger beyond the bulkhead.
- Local browser save data and Continue.
- A basic adaptive render pixel ratio and atmospheric lighting.

## Controls

### Desktop
- WASD / arrow keys: move.
- Mouse: look (click New Game or Continue to enter pointer lock).
- E / Enter: interact.
- Shift: run.
- Escape or Pause: return to menu and save.

### Touchscreen
- Left virtual stick: move.
- Drag on the right side: look.
- Use: interact.
- Run: move faster.
- Pause: return to menu and save.

Use landscape orientation for the most comfortable mobile layout.

## Run locally

Serve the `web` folder from any static HTTP server. For example:

```sh
python3 -m http.server 8000 --directory web
```

Then open `http://localhost:8000`. The page imports Three.js from jsDelivr, so an internet connection is required.

## Deployment

- `.github/workflows/prototype-check.yml` checks HTML structure and JavaScript module syntax, then uploads the static site as a downloadable workflow artifact.
- `.github/workflows/pages.yml` can deploy the `web` folder to GitHub Pages when manually dispatched.
- Before using Pages, open repository **Settings → Pages** and set the build/deployment source to **GitHub Actions**. Then run the deployment workflow. A successful workflow and a working Pages URL are required before calling it deployed.

## Known limitations

- This is a short greybox prototype, not a complete Chapter 1.
- The environment uses procedural primitive geometry and placeholder materials; final art, models, animation, audio, and authored lighting are not present.
- The photograph clue is a prototype placeholder and does not lock any new story canon.
- The current save is local to one browser/device; it is not cloud sync and is not an importable world file.
- Settings are informational placeholders; a full settings system is not implemented yet.
- No enemies, combat, boss encounter, full chapter progression, or finished cinematics are implemented.
- No APK or native desktop build is produced by this browser prototype.
- Runtime and performance have not yet been verified on the user's Android device.
