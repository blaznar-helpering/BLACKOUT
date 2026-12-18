# Main Menu, Saves, and Settings

**Status:** Design specification for the main BLACKOUT game.  
**Platforms:** PC and Android.  
**Engine:** Not selected yet; exact implementation will be adapted after engine selection.

## Main menu

The main menu should feel like BLACKOUT: dark, restrained, atmospheric, and readable. Avoid clutter and keep important actions obvious.

### Main menu options

1. **Continue**
   - Show only when a valid existing save/world file is found.
   - Resume the most recently played campaign from its latest valid checkpoint.
   - If multiple save slots are supported, let the player choose a slot and show chapter, play time, and last saved date.
   - If no valid save exists, hide or disable Continue and explain that no save was found.
   - Never overwrite a save just because Continue was selected.

2. **New Game**
   - Start a fresh Chapter 1 campaign.
   - Ask for confirmation if starting would replace an existing save slot.
   - Prefer a new slot when available; otherwise clearly explain which slot will be replaced.
   - Create the initial save after the opening setup is complete.

3. **Settings**
   - Open the settings screen described below.

4. **Credits**
   - Show the people and teams who contributed to the game, including development, story, art, animation, audio, voice performances, and special thanks.
   - Use real names/handles only with permission. Keep placeholders until credits are confirmed.

5. **Back / Exit**
   - Return to the previous screen or safely exit where the platform supports it.

### Menu presentation

- Game title and atmospheric background scene.
- Subtle ambient audio, with a mute/volume option available immediately.
- Clear focus/selection states for controller or keyboard navigation if those inputs are supported.
- Touch-friendly buttons with generous spacing on Android.
- Avoid tiny text and ensure strong contrast.
- Provide a reduced-motion option for menu animation.

## Continue and world/save files

The game should support continuing an existing campaign save. The final file format and import/export flow depend on the selected engine and platform.

- Detect valid local campaign saves on startup.
- If the platform permits importing an external world/save file, provide a clearly labeled Import Save option in the save management screen; do not assume arbitrary files can be accessed on every device.
- Validate imported data before loading it.
- Handle missing, damaged, incompatible, or older-version saves with a clear message.
- Never silently delete or overwrite a player's existing progress.
- Keep save format version information so future updates can migrate older saves safely.

## Autosave and checkpoints

Autosave should protect progress without interrupting gameplay.

### Major autosave moments

- At the beginning of a new chapter, after the opening sequence has safely completed.
- After each major chapter transition.
- Before and after major story sequences when a safe save point exists.
- At major boss-area milestones, including **arrival at the Colossus's mountain cave**, and after completing the encounter.
- After major puzzle or objective completion.
- At designated safe rooms or checkpoints.
- After important permanent story discoveries that should not need to be repeated.

### Save behavior

- Show a small, unobtrusive save indicator; do not interrupt dialogue or cutscenes.
- Use safe/atomic writes where the engine supports them, so a crash does not leave a half-written save.
- Keep a rotating backup or previous valid save when practical.
- Do not save during unstable transitions, active physics moments, or halfway through a one-way scripted sequence.
- On load, resume from the latest completed checkpoint, not from an unsafe mid-animation state.
- Allow manual save only at designated safe points if the final game design supports it.
- Do not claim cloud backup unless a real, tested cloud-save service is implemented.

## Settings

Settings should be grouped, understandable, and available from the main menu and pause menu. Apply changes immediately where safe, and include **Restore Defaults**.

### Graphics

- **Render distance:** Low / Medium / High / Ultra, with device-aware defaults.
- **Overall quality:** Low / Medium / High / Custom.
- **Shadows:** Off / Low / High.
- **Effects quality:** Low / Medium / High.
- **Texture quality:** Low / Medium / High, subject to device memory.
- **Resolution scale:** Performance / Balanced / Quality, where supported.
- **Anti-aliasing:** Off / Low / High, where supported.
- **Motion blur:** Off / On.
- **Depth of field:** Off / On, where supported.
- **V-sync / frame pacing:** available where supported by the platform.
- **Brightness:** calibrated with a sample image so dark scenes remain atmospheric but playable.

### Performance presets

- **Recommended (Mobile):** conservative render distance, lower shadow/effects cost, balanced resolution, and stable frame pacing.
- **Battery Saver:** lower graphics workload and frame-rate target where supported.
- **Balanced:** visual quality and performance compromise.
- **High Quality:** intended for capable devices; warn that battery use and heat may increase.

The game should detect broad device capability where the engine allows it, choose a safe initial preset, and let the player change it. Do not promise a fixed frame rate on every device. Profile on real low-, mid-, and high-range Android devices.

### Controls

- Mouse sensitivity and invert-look option on PC.
- Touch look sensitivity on Android.
- Adjustable touch button size and opacity.
- Toggle/hold options for supported actions.
- Controller settings if controller support is included.
- Remappable PC controls where supported.

### Audio

- Master volume.
- Music volume.
- Ambience volume.
- Sound effects volume.
- Dialogue / voice volume.
- Subtitle toggle.
- Subtitle size and background opacity.

### Accessibility and gameplay

- Subtitle language and text size where translations are available.
- Reduced motion.
- Camera shake intensity.
- Brightness calibration.
- Interaction prompt size.
- Hold/toggle interaction options where appropriate.
- Language selection when translations are available.

## Pause menu

During gameplay, provide:
- Resume
- Settings
- Restart checkpoint (with confirmation)
- Return to main menu (warn about unsaved progress; trigger a safe save first when possible)

## Acceptance checklist

- [ ] Continue appears only when a valid save exists.
- [ ] New Game starts a separate fresh campaign or clearly confirms replacement.
- [ ] Save import is validated and cannot silently overwrite progress.
- [ ] Autosave works at chapter transitions and major checkpoints.
- [ ] The Colossus cave arrival and encounter completion are checkpoint candidates.
- [ ] Interrupted saves recover to the last valid checkpoint.
- [ ] Settings persist after restarting the game.
- [ ] Mobile recommended preset is tested on real Android devices.
- [ ] Render-distance and quality settings have measurable performance effects.
- [ ] All menu controls are usable with touch.
- [ ] Credits contain only confirmed contributors and approved names.
