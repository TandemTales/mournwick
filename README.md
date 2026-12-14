# Mournwick

A Gothic action platformer for Windows and the web. Iria carries a bell through a flooded city where the last minute before the disaster keeps repeating. A letter from her brother has washed ashore seven years late.

## Play

[Play Mournwick online](https://tandemtales.github.io/mournwick/) in a desktop browser with a keyboard or controller.

Download the [Windows and web builds](https://github.com/TandemTales/mournwick/releases/latest) or play from a clone. The [web edition](web/README.md) includes the ready-to-serve [site](web/site). Run `node web/tools/serve.mjs` with Node.js 20 or newer and open [Mournwick in your browser](http://127.0.0.1:8811/). Browser and Windows saves are separate.

Open **Mournwick.exe** in the extracted Windows package or in **build**. The game runs offline from a single Windows x64 executable. Keep one version open at a time. The versions share a campaign file. See [Start here](build/Start%20here.txt) for a short guide.

**Pause → Walkthroughs** opens demonstrations of your current stage. Press Enter or A during a demonstration to try that section. R or View retries from the exact moment you took over. Esc or the Pause button returns to the paused game. The rehearsal has its own world, and the original enemies, clock, and checkpoint stay where you left them.

**F2** opens Practice from the title. Choose any district and stage. Left and Right change the practice difficulty. **F3** on a stage starts at the shrine or a guardian's second phase. Practice uses a temporary profile. Regular Chapter select moves your campaign checkpoint.

**F4** on a Practice stage opens walkthroughs. Watch the controls and direction above Iria. Each tick on the timeline marks a jump press. Press Space to pause or replay, Left and Right to seek by three seconds, S for half speed, and Enter to take control in Practice. Click the timeline for a precise jump in time. Comma and period step one simulation tick backward and forward. Press R to restart or Esc to return. On a controller use X, LB and RB, Y, A, View and B, respectively.

For the high heart at the start of **The Great Flue**, first jump to the iron grate on the right. Turn back near its left edge and hold Jump as you move left. Choose **Pause → Walkthroughs → Reach the heart** or [watch the short video](build/Great-Flue-Heart.mp4).

| Action | Keyboard defaults | Controller defaults |
| --- | --- | --- |
| Move and aim | Arrows or WASD | Left stick or D-pad |
| Jump, hold through a swing | Space or Z | A |
| Strike, hold to repeat | J | X |
| Strike independently of movement | | Tilt the right stick |
| Dash | Shift, C or K | B or RB |
| Sound a peal | V or L | Y |
| Cast equipped spell | F | LB |
| Next learned spell | Q | Click right stick |
| Enter or leave a revealed arch | W or Up | Left stick up or D-pad up |
| Return to a shrine | R | View |
| Pause | Esc or P | Menu |
| Confirm or back | Enter or Esc | A or B |
| Practice on title | F2 | View |
| Midpoint on Practice stage menu | F3 | Y |
| Walkthroughs on Practice stage menu | F4 | X |
| Fullscreen | F11 or Alt+Enter | Options |

Open **Options → Custom controls** to change gameplay bindings. Menu navigation stays available. Press Enter or A on a cell to reassign it. Duplicate primary assignments swap. Delete clears an alternate and Esc cancels.

**Pause on focus loss** freezes play when Windows switches away. If the game regains focus within 0.55 seconds, the action continues automatically. A longer interruption brings up a pause screen identifying the cause. You can turn this option off.

### Spells and hidden rooms

Open **Pause → Spellbook** to see spell effects, costs and unlock requirements. Choose a learned spell with Enter or A to equip it and resume. Tap **F** to cast. Tap **Q** to cycle through your learned spells without pausing.

Iria begins with 36 mana. Each level adds 4 maximum mana. Defeating an enemy earns 10 XP and restores 4 mana. A guardian is worth 50 XP. Mana also returns gradually, faster at level 10. Lanterns restore 8 mana. Shrines, level increases and stage starts refill the meter. The peal still uses sparks.

| Spell | Learned at | Mana | Effect |
| --- | --- | ---: | --- |
| Wicklight | Start | 12 | A wisp hunts the nearest enemy for 4 damage. |
| Mend | Level 2, 20 XP | 30 | Recover two hearts. |
| Glass Ward | Level 4, 160 XP | 22 | Block one hit in the next eight seconds. Falls still cost a heart. |
| Starfall | Level 7, 580 XP | 36 | Hit each foe within half a screen for 9 damage. |
| Winterbind | First hidden font | 20 | Clear nearby shots, deal 3 damage and freeze lesser foes. |
| Bloodrose | Fourth hidden font | 28 | Deal 6 damage nearby and recover up to two hearts. |

Each district hides one room on each of its three routes. The first holds a font. The other two hold echoes that refill your mana and sparks once. Check Chapter select for clues. Open the Spellbook on a completed route to reread the room’s verse.

For gaps without a hanging bell, hold Jump and dash near the top of your arc. Some landings crumble, so look ahead before taking off. On Courier and Penitent, hearts restore two health and lanterns and seals no longer heal. Pilgrim keeps three-health hearts and the extra healing from lanterns and seals.

Each restored font grants **30 XP and 3 permanent maximum mana** once per room. Use either arch or **Pause → Leave hidden room** to return to the same spot. Your route waits while you explore. A restart or reload takes you to the route checkpoint.

Campaign saves keep XP, fonts, echoes and the equipped spell. Older saves receive XP for recorded kills, including a bonus for each guardian already cleared. Practice and walkthrough rehearsals leave the campaign untouched. The Vigil uses your campaign magic without awarding campaign XP.

### The journey

- Release Jump early for a short hop. At a gap with a hanging bell, run and jump near the edge. Aim diagonally up and forward and press Strike as you rise. Your whip must touch the hanging bell or its gold loop. Keep holding Jump through the swing for maximum distance.
- Standing strikes pass over hounds and spiders. Stand still and hold Down + Strike to whip low, or jump and strike downward.
- Strike upward or diagonally to bring down fliers. A downward hit in the air bounces Iria and refreshes her air dash. Return any orb marked with a gold ring by striking it.
- Break lanterns for sparks. Three sparks let you sound a peal. It briefly protects Iria and disperses nearby projectiles.
- Each red seal opens when its marked enemies fall. Gold seals open when all three bells sound. Pass a shrine to heal and save.
- Every district has one lost letter, above the second route. Try heading back along a higher path. Each pair adds a heart. All eight change the ending.
- Finish the story to unlock **The Vigil**, a timed run through all eight wardens with two hearts restored between fights.
- The **Music room** has 18 original pieces. Use Left and Right for tracks, Space for pause, and click on the timeline to seek. Press F3 to see a painting without the controls.

Progress and options are stored under `%APPDATA%\Godot\app_userdata\Mournwick` in `mournwick.cfg`. The previous successful write is kept as `mournwick.cfg.bak`. If the main file is empty or incomplete, the game tries a complete pending write and then the backup. Starting a new journey replaces campaign progress after confirmation.

## Source

Open [game/project.godot](game/project.godot) with Godot 4.7.2. The project uses GDScript, a 90 Hz simulation and the compatibility renderer. The logical canvas is 1600 by 900. The standard Windows export template is required for the standalone build. All artwork, music and sound files are included.

- [Game flow](game/code/main.gd) handles the front end, input, save transitions and practice.
- [Grimoire](game/code/grimoire.gd) defines progression, mana and spell effects. [Hollows](game/code/hollows.gd) defines 24 optional rooms and their entrances.
- [Journey](game/code/journey.gd) contains simulation, combat and collision. [Chronicle](game/code/chronicle.gd) and [Roads](game/code/roads.gd) contain the narrative and authored levels. The [wardens](game/code/wardens.gd) have separate [signature moves](game/code/passions.gd).
- [Stage](game/code/stage.gd), [characters](game/code/figures.gd), [courier animation](game/code/courier_rig.gd), [weather](game/code/weather.gd), [effects](game/code/magic.gd) and [shaders](game/shaders) draw gameplay. [Atlas](game/code/atlas.gd) draws the chart, practice and binding menus.
- The [walkthrough player](game/code/guide.gd) simulates [recorded controls](game/guides.json) at 90 Hz. After changing movement, stage or enemy logic, run `godot --headless --path game --script res://test/record.gd` to refresh all recordings. The verification suite replays the resulting 195 clips from the entrance on all three difficulties.
- Original paintings and character art were generated using OpenAI Image Generation. [Artwork](game/art) and [prompts](source/prompts) are included. The bell icon and iron links are vector drawings.
- The original score, instruments and synthetic sound effects are in [source](source). To regenerate, use Python with NumPy, SciPy and FFmpeg on PATH. Run `python source/score.py all`, `python source/nocturnes.py`, `python source/foley.py`, `python source/details.py`, `python source/voices.py`, `python source/ribbon.py` and `python source/memories.py`. These commands rewrite the project audio. Reimport the project before exporting.
- See [Notices](build/Notices.txt) for Godot, bundled libraries and the Cinzel and Spectral font licenses.

## Local verification

Import the project once in the editor, then run from this directory in PowerShell. The build and check scripts default to the installed Godot location and accept a different console executable through `-Godot` when needed.

```powershell
.\tools\check.ps1
$version = (Select-String -Path game/code/main.gd -Pattern '^const BUILD = "(\d+)"').Matches[0].Groups[1].Value
.\tools\build.ps1 -Version $version
.\tools\smoke.ps1 -Version $version
```

Use the build number in `game/code/main.gd` for both commands. Tests isolate the Windows roaming profile under `qa`. Checks include traversal, hidden paths, reflections, boss fights, saves, menu labels, inputs, the campaign and The Vigil. The packaged smoke test starts the executable in headless mode at several points and checks the version, state and audio. Graphical checks are separate. Test scripts under [game/test](game/test) are excluded from the executable.

The [all-letter test](game/test/post.gd) gathers each letter with player inputs, verifies it on disk, and returns to the bell before finishing the stage. The [hidden-room test](game/test/hollows.gd) uses normal controls to discover and traverse every room on all three difficulties. [Spell tests](game/test/spells.gd) check progression, combat, controls and old saves. [Render checks](game/test/exhibit.gd) sample three points in each of the 32 stages and both ends of each hidden room with GPU rendering. [Movie capture](game/test/film.gd) uses the Godot movie writer at 60 fps with the playable walkthrough controls. Pass `reel` after `--` for the gameplay montage or `flue` for the jump demonstration. These tests require an isolated APPDATA location under `qa/profile`.

Use `.\tools\release.ps1 -Version $version -IncludeSource` after exporting to package the Windows game and the editable source. The script checks SHA-256 hashes for every archive entry and leaves earlier numbered packages in place.

