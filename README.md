# BLACKOUT

BLACKOUT is an original first-person sci-fi horror/action game planned for **PC and Android**. The campaign is told through chapters, with cinematic atmosphere, exploration, environmental storytelling, mysteries, and major monster encounters.

This repository is for the **main BLACKOUT game**. It is separate from the abandoned universal visual-script experiment.

## Download for Android

[![Download BLACKOUT Android test APK](https://img.shields.io/badge/Download-Android%20Test%20APK-2ea44f?style=for-the-badge&logo=android)](https://github.com/blaznar-helpering/BLACKOUT/releases/download/latest-test-apk/BLACKOUT-debug.apk)

This is a **debug testing build**, not the permanently signed release. Android may show an installation warning. Reliable in-place updates require the project's permanent Android signing key to be configured.

## Development approach

- Build the campaign **one chapter at a time**.
- Keep a single story bible so later chapters preserve earlier clues and established lore.
- Prioritize a playable, polished Chapter 1 before expanding the campaign.
- Plan for PC and Android controls and performance.
- Stream or unload world sections that are not needed, rather than keeping the entire world active.
- Add autosaves at sensible intervals and at important checkpoints.
- Keep implementation status honest: planned, implemented, deployed, and device-tested are different states.

## Campaign

The main game is planned for 12 chapters. Chapter 1 is **The Incident**. It opens with the scientist protagonist finishing a late-night grocery trip, driving home around midnight, being hit by a reckless drunk truck driver, and waking in a recovery bed inside their research facility. The unexplained transition is an intentional mystery. Facility photographs and environmental clues become more meaningful as the series progresses.

See:
- [Story Bible](docs/STORY_BIBLE.md)
- [Chapter 1: The Incident](docs/CHAPTER_01_THE_INCIDENT.md)
- [Technical Plan](docs/TECHNICAL_PLAN.md)
- [Main Menu, Saves, and Settings](docs/MENU_SAVE_SETTINGS.md)
- [Core Gameplay Systems](docs/CORE_GAMEPLAY_SYSTEMS.md)
- [Campaign Roadmap](docs/CAMPAIGN_ROADMAP.md)
- [Browser Prototype](docs/WEB_PROTOTYPE.md)

## Current implementation

The `prototype/web-first-playable` branch contains an initial browser-based 3D prototype in `web/`, using Three.js. It includes a small Chapter 1 facility slice, desktop and touchscreen controls, a photograph clue, a security terminal, a bulkhead, a checkpoint, and local browser saving.

The prototype is a greybox and is **not yet runtime-tested on the target Android device**. It is not a complete chapter, native APK, or finished PC build. GitHub Pages deployment is configured in `.github/workflows/pages.yml`; a successful workflow run and a working Pages URL are still required before calling it deployed.

## Development branches

- `main`: story and technical planning.
- `prototype/web-first-playable`: initial browser-based playable slice.
