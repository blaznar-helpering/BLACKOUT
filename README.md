# BLACKOUT

BLACKOUT is an original first-person sci-fi horror/action game planned for **PC and Android**. The campaign is told through chapters, with cinematic atmosphere, exploration, environmental storytelling, mysteries, and major monster encounters.

This repository is for the **main BLACKOUT game**. It is separate from the abandoned universal visual-script experiment.

## Download for Android

Get the newest tester APK from [Releases](https://github.com/blaznar-helpering/BLACKOUT/releases).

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

## Current implementation

The `godot/` folder is the beginning of the native Godot 4 project, using the Mobile renderer. It currently has a functional main menu, New Game, Continue with a local checkpoint save, a settings screen, a first-person corridor greybox, pause/menu return, and basic touchscreen movement/look controls. Graphics presets currently adjust frame caps, visible camera distance, and the number of dynamic corridor lights; brightness, FOV, sensitivity, and invert-look settings are persisted.

This is an early foundation, **not a finished chapter or Android APK**. It has not yet been run in Godot Editor or tested on a physical Android device. The GitHub Actions Godot validation workflow is intended to check project import/startup; a passing CI run is not a substitute for visual or device testing.

See [Godot implementation notes](docs/GODOT_IMPLEMENTATION.md).

## Development branches

- `main`: story and technical planning.
- `prototype/web-first-playable`: playable Godot build.
