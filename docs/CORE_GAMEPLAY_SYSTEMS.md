# Core Gameplay Systems

**Status:** Pre-production specification. These are design requirements, not implemented features.
**Platforms:** PC and Android. **Engine:** Not selected.

## Gameplay pillars
- First-person sci-fi horror/action.
- Linear chapter progression with optional exploration and discoverable clues.
- Tension comes from atmosphere, uncertainty, sound, pacing, and meaningful threats.
- Major encounters should feel distinct and story-relevant.
- Controls and interface must work on both mouse/keyboard and touchscreens.

## Player controller
- Walking, running, crouching, and looking are candidate actions; final movement set is to be approved during Chapter 1 design.
- Consistent collision, slopes, stairs, and doorway handling.
- Configurable look sensitivity, invert-look, and input options.
- Mobile layout supports left-side movement and right-side camera look, with adjustable button size, spacing, and opacity.
- Avoid requiring precise multi-finger gestures for essential actions.
- Provide clear feedback for blocked movement and interactable objects.

## Interaction system
- Context-sensitive interaction prompts.
- Support doors, switches, terminals, notes, photographs, pickups, puzzle objects, and scripted scene triggers.
- Interactions should be readable at a glance and usable with touch or a single PC input.
- Important objects need a consistent visual/audio language without highlighting every decoration.
- Record permanent discoveries in a clue/journal system only when the story design calls for it.

## Objectives and progression
- One clear primary objective at a time unless a deliberate sequence requires otherwise.
- Optional clues should not block the main path.
- Objective updates should be concise and diegetic where practical.
- Chapter transitions must preserve the correct checkpoint, discovered clues, and story flags.
- Do not reveal future chapter answers through objective text.

## Threat and enemy framework
- Build enemies from reusable components: perception, navigation, state/behavior, attack or pressure behavior, damage/reaction, and encounter cleanup.
- Use authored encounter boundaries and pacing; avoid spawning threats unfairly behind the player.
- Enemies outside active gameplay areas should use simplified or inactive logic.
- Provide readable warning cues and fair recovery opportunities.
- Exact enemy roster, behavior, and combat rules remain chapter-specific and undecided until designed.

## Combat and player feedback
- Combat is not assumed to be present in every chapter.
- Decide per encounter whether the intended response is avoidance, hiding, puzzle-solving, escape, or direct confrontation.
- If combat is used, communicate hit feedback, enemy state, and resource consequences clearly.
- Avoid making mobile combat depend on tiny buttons or extremely precise aiming.
- Weapon inventory, weapon types, damage values, and resource economy are not canon yet and must not be invented as established facts.

## Cinematics and scripted events
- Support first-person scripted sequences and camera transitions.
- Give players a clear cue when control is temporarily limited and return control reliably afterward.
- Skip options may be considered for repeatable cinematics; critical story information must remain available through subtitles or logs.
- Save only at safe points around major sequences, not halfway through unstable transitions.

## Clues and narrative tracking
- Photographs and environmental details are recurring narrative devices.
- Track clue identity and discovery state without automatically explaining their meaning.
- The clue system must preserve mystery: descriptions should record what the player sees, not speculate on the answer.
- Future reveals must be checked against earlier clue placements in the Story Bible.

## Failure, checkpoints, and restart
- Failure should return the player to the latest safe checkpoint.
- Restart checkpoint must require confirmation.
- Avoid losing permanent discoveries or completed objectives when a checkpoint reloads.
- Do not autosave during unstable physics, death/failure transitions, or one-way sequences.

## UI and feedback
- Keep HUD minimal and atmospheric.
- Use clear objective, interaction, save, and accessibility feedback.
- Subtitle important dialogue and meaningful audio information.
- Support readable text sizes and high-contrast prompts on mobile.
- Any health, stamina, ammunition, or inventory HUD is pending final gameplay decisions.

## Audio and visual direction
- Use layered ambience, localized sound cues, restrained music, and purposeful silence.
- Audio must support navigation and tension without being the only way to understand a required instruction.
- Lighting should guide attention while keeping essential paths readable.
- Use performance-aware effects and scalable post-processing.
- Avoid excessive camera shake and provide a reduced-motion option.

## Performance and stability
- Stream or deactivate distant sections and unnecessary actors.
- Use level-of-detail, occlusion/visibility culling, and texture budgets where supported.
- Pool frequently reused objects when appropriate.
- Profile CPU, GPU, memory, loading, thermal behavior, and battery use on real Android devices.
- Include a low-end fallback quality preset and graceful handling of memory pressure.

## Acceptance gates
- [ ] Core movement and interaction work with PC and Android input.
- [ ] Touch controls can be resized and repositioned or otherwise comfortably configured.
- [ ] Objectives and chapter transitions preserve progress correctly.
- [ ] Enemy logic can be disabled or simplified outside active encounters.
- [ ] Scripted sequences reliably return control to the player.
- [ ] Clues are tracked without prematurely explaining mysteries.
- [ ] Checkpoint reloads preserve intended progression.
- [ ] Audio, subtitles, brightness, and reduced-motion settings work.
- [ ] Performance is measured on actual target devices.
- [ ] No feature is marked complete without implementation and test evidence.
