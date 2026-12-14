# Mournwick for the web

This is the web edition of Mournwick 014. It includes 32 stages, 24 hidden rooms, six spells, two endings, 18 original tracks, 195 walkthroughs, Practice, and The Vigil. The Godot project and browser packaging tools are self-contained here. The Windows project and its saves are independent.

## Play online

[Play on GitHub Pages](https://tandemtales.github.io/mournwick/). Every push to `main` rebuilds this edition from `web/game` and `web/shell` with Godot 4.7.2. The [deployment workflow](https://github.com/TandemTales/mournwick/actions/workflows/pages.yml) verifies the packs and publishes the freshly generated site. You can also run it manually on `main` from the Actions tab.

Edit the web project for changes that should appear online. The Windows project in the repository root is independent. The checked-in `web/site` folder serves local play and can be refreshed using the release command below.

## Play on this PC

Double-click [Play.cmd](Play.cmd) and leave its server running. Open [Mournwick](http://127.0.0.1:8811/) in a current desktop browser with WebGL 2 and hardware acceleration. The launcher uses Node.js 20 or newer. The game needs no account and makes no external requests. A keypress or click enables game audio in browsers that restrict autoplay. Use **Quit** on the title screen to finish the session and **Play again** to reload.

If the server is already running, the launcher opens the same address. To start it manually, run `node tools/serve.mjs` from this folder. The server listens only on the local computer. The browser needs the HTTP address because opening index.html directly blocks required file requests.

The game saves at the same checkpoints as the Windows edition. Use the same browser profile, address and port to resume. Allow site data and keep one copy of the game running at a time. Clearing site data removes progress. Private browsing may discard it when you close the window. A hosted copy has its own save.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move and aim | Arrows or WASD | Left stick or D-pad |
| Jump, hold through a swing | Space or Z | A |
| Strike, hold to repeat | J | X or right stick |
| Dash | Shift, C or K | B or RB |
| Peal | V or L | Y |
| Cast spell | F | LB |
| Next learned spell | Q | Click right stick |
| Enter or leave a revealed arch | Up or W | Left stick up or D-pad up |
| Return to a shrine | R | View |
| Pause | Esc or P | Menu |
| Select or back | Enter or Esc | A or B |
| Practice on the title screen | F2 | View |
| Start at a midpoint in Practice | F3 | Y |
| Watch a walkthrough in Practice | F4 | X |
| Fullscreen | Alt+Enter or F11 | Options |

A browser may reserve some keys. Use Alt+Enter or **Options → Fullscreen** when F11 is taken, and P to pause without leaving fullscreen. Browser fullscreen requires a user action. Connect a controller and press a button while the game is focused to activate it. The controls are the same as on desktop. A keyboard or controller is required.

Use **Pause → Walkthroughs** to watch a section of the current stage. Enter lets you try that section, R resets it and Esc returns you to the paused game. For the high heart on The Great Flue, jump onto the grate to the right, turn at its left edge, then hold Jump while moving left.

Standing strikes pass over hounds and spiders. Stand still and hold Down + Strike to whip low, or jump and strike downward.

At a gap with a hanging bell, run and jump near the edge. Aim diagonally up and forward and press Strike as you rise. Your whip must touch the hanging bell or its gold loop. Keep holding Jump through the swing for maximum distance.

## The Spellbook

Open **Pause → Spellbook** to choose a learned spell. Start with Wicklight and earn 10 XP per enemy and 50 per guardian. Learn Mend at level 2, Glass Ward at level 4 and Starfall at level 7. Levels increase maximum mana by 4. Mana returns over time, from fallen enemies and lanterns, and at shrine bells. Peals still cost three sparks.

Each district hides one room on each of its three routes. The first holds a font. The other two hold echoes that refill your mana and sparks once. Check Chapter select for clues. Open the Spellbook on a completed route to reread the room’s verse.

For gaps without a hanging bell, hold Jump and dash near the top of your arc. Some landings crumble, so look ahead before taking off. On Courier and Penitent, hearts restore two health and lanterns and seals no longer heal. Pilgrim keeps three-health hearts and the extra healing from lanterns and seals.

Each restored font grants 30 XP and 3 extra maximum mana. Your first font teaches Winterbind and your fourth teaches Bloodrose. Use either arch or **Pause → Leave hidden room** to return to your route. Reloading starts from the regular checkpoint. Older saves receive XP credit for recorded kills and guardian victories.

## Put the game on a website

Extract the numbered **Mournwick-Web** ZIP. Upload the **contents** to one directory on a static host with HTTPS. The archive has index.html at its root. The files also work under a URL subdirectory. Keep the names and letter case intact. Serve JavaScript as JavaScript, and serve .bin files as plain binary files. The loader handles their internal compression. No cross-origin isolation, plugins, build service, public backend, account or CDN is needed. If embedding the game, allow fullscreen and gamepad access and give the frame keyboard focus.

An update should publish the new files first and index.html last. Prefer revalidation for the HTML and cache the files with hexadecimal hashes in their names. The initial engine and data download is about 21 MB. The full set of data is about 242 MB and each file is below 12 MB. Remaining paintings and music are loaded at scene boundaries. During a campaign, the next stage is prefetched unless the browser requests data saving. On a slow connection keep the server available for later stages. A failed download offers Retry.

## Rebuild from source

The source ZIP contains the independent Godot project, HTML shell, scripts, artwork, effects, and music. It excludes generated exports and test profiles. Use Godot 4.7.2 with its matching export templates and Node.js 20 or newer. Run from PowerShell inside this folder. Supply `-Godot` with the path to your console editor if needed.

```powershell
.\tools\build.ps1
.\tools\release.ps1 -Version 006 -IncludeSource
.\Play.cmd
```

Use a fresh three-digit web build number. The in-game version is 014. The build creates a normal single-threaded Godot export under qa/raw, then prepares qa/preview. The release command verifies it, builds an uploadable ZIP and refreshes site. The standard editor export is an intermediate step. The custom loader is generated by pack.mjs. It validates every resource and repackages its original bytes without recompressing images or audio with a lossy codec.

For optional regression checks, run `.\tools\check.ps1`. The browser tests use Playwright with an installed Chrome or Edge and their own isolated profiles. Run `node tools/browser-test.cjs 8811 chrome` or `node tools/browser-recovery.cjs 8811 chrome` against the running local server. To test both endings and The Vigil with simulated inputs, run `.\tools\test-export.ps1` after building, followed by `node tools/tour.cjs`. This creates a separate instrumented export under qa/tour, excluded from the playable build.

Run `node tools/browser-spells.cjs 8811 chrome` to play through the first hidden room with timed keyboard inputs and verify the equipped spell after a reload. The script saves screenshots under qa.

[Engine and font notices](shell/notices.txt)

