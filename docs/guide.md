# Silvex guide

Everything in detail for **Silvex 3.5.0** (engine `1.3-33`). For the short version, see the [README](../README.md).

## Console Game vs Windows Game

On the **Setup Wizard** (`Add your game`), the **Setup** page, the **Play** page (**Change Game**), and the **Sidebar** (`+ Add a Game…`), choose between two options:

- **Console Game:** select a compatible console game folder or `.exe` to use the full Graphics, Upscaling, Frame Generation, Shaders, Mods, and Saves flow.
- **Windows Game:** select any supported 32-bit (`i386`) or 64-bit (`x86_64`) Windows `.exe` (`PE32` / `PE32+`) to open it inside an isolated prefix in **Bottles**.

If a selected game sits on an external drive instead of your Mac's internal SSD, Silvex shows an external SSD readiness warning because slower drives can cause stalls and long loads.

## Bottles (Windows `.exe`)

<p align="center"><img src="bottles-page.png" width="480" alt="The Bottles page for 32-bit and 64-bit Windows games and apps"></p>

- **Isolated prefixes & engines:** manage multiple Wine prefixes under `~/Library/Application Support/Silvex/Bottles`, install checksum-verified `EngineManifest` v0 engines (local JSON or URL), switch engines, or roll back.
- **Allot Storage (`D:`–`Y:`):** attach instant **Folder Drives** or hard-capped **APFS Drives** (`.sparsebundle` via `hdiutil`) with a 2 GB host safety reserve. Drives mount automatically on launch, and removing a Folder Drive never deletes your custom external folder.
- **Renderer & compatibility:** pick `D3DMetal`, `DXMT`, `DXVK`, `VKD3D`, or `WineD3D`, apply presets (`Default`, `Balanced`, `Max FPS`, `Legacy 32-bit`, `Debug HUD`), choose Windows version (`11`/`10`/`8.1`/`7`), Retina DPI, Virtual desktop, DLL overrides, MetalFX, DXR, Metal 4, Metal HUD, FPS limit, Large Address Aware (32-bit), Advertise AVX, macOS Game Mode wrapper, and optional compatibility shims (`int2e`, `nvapi`, `d3d12-stub`).
- **Utilities & diagnostics:** launch `winecfg`, `regedit`, `taskmgr`, `cmd`, `control`, `explorer`, run a one-off `.exe`, set per-program launch arguments, stop Wine cleanly (**Stop Wine**), export a standalone `.app` shortcut, inspect the streaming 250-line log viewer, and run **Engine Diagnostics**.

## Picture settings

| Key | Preset | Render size | Output | Frame generation | Meant for |
| --- | --- | --- | --- | --- | --- |
| 1 | **Native 40** | 768 × 432 | 1080p | Off | Lowest input delay |
| 2 | **Smooth 1080** | 864 × 480 | 1080p | 2x | 16 GB Macs and MacBook Air (on a MacBook Air M5: 864 × 480, 4x) |
| 3 | **Quality 1080** | 1152 × 656 | 1080p | 2x | Full shadows |
| 4 | **Low Memory** | 768 × 432 | 720p | Off | The lightest picture, for a Mac that struggles |
| 5 | **Detail 1080** | 1264 × 720 | 1080p | 2x | Max and Ultra with 32 GB |

**Automatic** picks one of these for your Mac, and is on for new games. On a MacBook Air M5 it picks a set of its own instead: 640 × 368 to 720p with 2x, sharpness 58, rich plants and rich light, and no background blur or dark corners. Choosing a preset or moving any control turns it off, and **Automatic** (key 0) turns it back on. A blue arrow beside a control undoes that one change.

**Graphics** also sets the resolution, render scale, sharpness, water, view distance, traffic and crowds. Changes apply the next time you play, except for the upscaler and extra sharpening. The two that matter most for smoothness:

- **Frame rate** is the most frames the game renders each second. **Auto** holds a MacBook Air to 20 in the game world, or 15 with 4x, so heat does not slow it down halfway through. The intro and menus run at 30.
- **Resolution** offers 1440p and 4K on an M3 Pro or better with 24 GB of memory. The game then uses its larger profile, which needs more memory and runs warmer. **Upscaler mode** sets how large it renders. From 3.5.0, **Display aspect / ultrawide** under **Graphics → More** also adds `16:10` (`1728 × 1080`) and `21:9` (`2560 × 1080` and `3440 × 1440`). We have not formally measured these modes in long play yet.
- **Render scale** stops at 66% for a 1080p output, or 62% with Ultra water. The game itself cannot start with a larger picture: it runs out of the memory it sets aside for it.
- **Quick response** shows each real frame at once and predicts the pictures after it, in place of making them between two real frames, which holds the newer one back. It is on with 3x and 4x, and off with 2x, where you can turn it on. A prediction can be wrong for a moment, for example at the edge of something that turns. Turn it off if you prefer cleaner edges to quicker controls.
- **Frame generation** is how many frames you see for each rendered one. 20 rendered at 2x shows up to 40, and at 3x up to 60. 3x and 4x can smear fast motion, and have not been tested in long play. Each made frame shows the moment it is on your screen for, and text and the map stay whole.

Also on that page:

- **Long session** is a lighter world and render without picture fixes. It is what the Smooth 1080 preset starts with on a MacBook Air M5, because it kept more real frames once that Mac was hot. Turn it off for a finer picture.
- **MacBook Air M5** has four sets. **Steady 40** aims at 40 frames a second on screen, whatever the game renders: about 3x at 13 rendered frames, 4x at 10 and 5x at 8. It makes a third fewer pictures than 60 needs, renders 960 × 544, and turns on two helpers for the processor, which is what holds a warm MacBook Air back. On that Mac it is also on the Play page. **Performance** renders 864 × 480 in the lightest world, without screen effects. **Quality** renders 1120 × 624 with steady edges. **Best picture** renders 1264 × 720, the most the game can, with a longer view and steadier light, and aims at 40 on screen. It is the warmest of the four. [What is in it](performance.md#best-picture)
- **Upscaler** is what builds the full picture from the smaller one the game renders. **MetalFX** is the default: on a MacBook Air M5 it was both the closest to the true picture and quicker than **FSR 3.1**. FSR 1, Bicubic and Bilinear use one frame only, so fine detail flickers. **Extra sharpening** is AMD's CAS on top of any of them. **Fine detail** gives back the thin lines and textures MetalFX leaves soft. It is on, and Sharpness sets how strong it is. These three also change while the game runs. **Upscaling quality** sets the render scale to AMD's four sizes.
- **HDR** shows the game's own HDR picture. You see the switch when your screen can show more than plain white. A MacBook Air has a little room for it only below full brightness, so expect a small difference there. HDR is off by default: we have not tested it in a game. If the game stops at its start screen, turn it off.
- **Screen scaling** is the last step to your display. **Edge** is the default: in our test it came closer to a sharp picture than MetalFX and took half the graphics time.
- **Steady play** makes the world lighter in small steps when the Mac gets hot or short of memory. It steps in at the first signs of heat, before the speed is gone, and stops when a step brings nothing. **Balanced** is the default on a Mac without a fan. It never goes above your own settings.
- **Picture fixes** are steadier thin edges, smoother light, and reflections on car glass without blocks. They cost frames, so they are off unless you turn them on.
- **How frames are made** chooses the method for generated frames. **Smart** is the default. The other three are there if you see trails or tearing. Before M5, all four are Apple's MetalFX.
- **Screen effects** turns blur, dark corners and heat haze on or off. Motion blur is off by default, because it smears generated frames. **Richer trees and grass** and **Richer light and surfaces** go above the game's own picture, and cost frames.
- **Scenery flicker fix** and **Brighter shadows** (under **Graphics → More** from 3.5.0): **Scenery flicker fix** waits for culling to settle before drawing (`SVX_WAIT_FOR_CULL=1`), and **Brighter shadows** raises the ambient shadow floor (`SVX_AMBIENT_FLOOR=0.34`, `SVX_AMBIENT_REFLECT_FLOOR=0.22`) for scenes that look too dark.
- **16 GB & M5 Air tuning (3.5.0):** all `<= 16 GB` Macs automatically use lower-contention compiler/worker caps, Apple M5 (`1010`) 16 GB Macs auto-select the `m5-16gb-air` profile, M3/M4 (`1009`) Macs keep the alias-visibility safeguard enabled, and **Steady play** reacts faster when memory runs short (`35 s` normal, `10 s` under severe pressure).
- **Hide the launcher window:** press `⌘H` (**Silvex → Hide Silvex**) while playing.

<p align="center"><img src="graphics-page.png" width="480" alt="The Graphics page with the preset picker and picture settings"></p>

### Hardware ray tracing

**Graphics → Hardware ray tracing** replaces the engine's estimated light with the game's own rays. Shade and reflections look right, and it costs frames, heat and up to 256 MB more graphics memory on a 16 GB Mac. It needs an M3 or newer.

- It uses shaders of its own. The first start with it makes them once, beside the ones you have.
- **Sharp ray tracing → Use These** sets what goes best with it: the largest render at 1080p, sharpness 58, 2x frames, steady edges, a light world, and no blur, haze or dark corners.
- A player reported 43 to 45 FPS on screen at 2x with those settings, on a MacBook Pro M5 with 16 GB. That Mac has a fan. On a MacBook Air, expect less.

### Share your graphics

**Graphics → Overview → Enter Code…** (or search `Enter Code` with `⌘K`) lets you paste a settings code. **Graphics → Share settings** shows your code, such as `K7M2QX`, with **Copy Code**. On the other Mac, **Enter Code…** shows what it changes and asks before it does, and one click undoes it.

A preset, Long session or Sharp ray tracing is six characters, also with one more change. Each further change adds two or three. The code holds the settings themselves, so it needs no account and no internet, and there is nothing about you, your game or your Mac in it. Codes from 2.0 still work.

### Measured results

Smooth 1080 on a fanless MacBook Air M5 with 16 GB, once it was warm. The first row is version 2.0 with 4x frame generation, in three runs of about a minute and a half. The others are version 1.1 with 2x:

| Scene | Rendered FPS | FPS on screen |
| --- | --- | --- |
| Story scenes, 2.0 | 10 to 12 | 44 to 51 |
| Story scenes, 1.1 | About 19.5 | About 39 |
| Open world, 1.1 | 11 to 16 | 22 to 31 |

On a hot MacBook Air M5 at 4x, Long session gave 9.5 rendered FPS where the earlier Smooth 1080 gave 8.3, with about 20% less graphics energy for each frame and 54 FPS on screen. Those runs used engine 1.3-13 with 45% render scale. Versions 2.2 to 3.5.0 as a whole have not been measured in long play yet.

It is not a steady 60. The game's own work on the CPU is the main limit outdoors. The game uses about 11 GB of memory, so close other large apps on a 16 GB Mac.

Generated frames make motion smoother. They do not make controls faster: those follow the rendered frames. Without **Quick response** they come about one more frame later. The 40 in Native 40 is a target, and this Mac did not reach it in version 1.0.

[How it works, Terminal options and how to measure](performance.md)

## Controls

Pair a DualSense, DualShock or other controller in macOS, or use the keyboard and mouse:

| Key | On foot | Driving |
| --- | --- | --- |
| W A S D | Move | Gas, steer, brake |
| F | Get in | Get out |
| G | Switch to driving keys | Switch to walking keys |
| H | Driving keys on | |
| Space, Shift | Jump, sprint | |
| Mouse | Look, aim, fire | |
| E, Q, Tab | RB, cover, weapon wheel | E is the horn |
| Esc | Pause, and show the mouse. A click goes back to the game | |
| Fn + F6, F10, F11 | Free the pointer, in-game settings, full screen | |

> [!TIP]
> If W walks when you want to drive, let go of it and tap **G**. In a boat, tap **H** and hold **W**.

**Controls → Remap Buttons and Keys** changes them.

**Controls → Keyboard layout** keeps the keys in the same place on an AZERTY, QWERTZ or Colemak keyboard: W A S D is Z Q S D on AZERTY. **Automatic** follows your Mac. **Custom**, or **Change Keys…**, lets you set your own key for every action: click the action, then press the key. It is the same list as the game's own key settings, so a change in either place shows in both. Choosing a ready-made layout puts your own keys aside, and **Custom** brings them back.

**Graphics → Show frame rate** starts with Silvex's own counter on by default in the left corner: **Silvex FPS** (or **Silvex FG** with frame generation) above CPU and GPU use. **Metal HUD** shows Apple's figures on the right instead: every frame shown, graphics time, memory and a chart. **Off** hides the overlay completely.

**Graphics → Hide the overlay** hides the overlay completely (no label, no drawing, and no extra CPU or GPU polling). For Silvex's counter it works while you play. With **Metal HUD**, it applies at the next start.

**Full screen** uses macOS's own, and the game runs as an app of its own, called Silvex Launcher. macOS decides whether to turn on Game Mode for it. That part has not been confirmed yet.

### Steam Link

You can play on a phone, a TV or a handheld such as the AYN Odin 2 Portal, with its own controls:

1. Install Steam on the Mac. In Steam, choose **Games → Add a Non-Steam Game** and pick **Silvex**.
2. On the other device, open **Steam Link**, connect to the Mac and start Silvex from your library.
3. Choose your game in Silvex and click **Play**.

Steam gives the Mac a virtual controller, which the engine used to leave out. We checked that the engine's controller library now accepts it, but **nobody has played this way yet**. Tell us how it goes. Streaming takes some graphics time of its own.

## Mods

Open **Mods** and drop a `.zip`, `.7z` or `.rar` on the page, just as you downloaded it. Silvex takes the plugin and its settings out of it, puts them in a folder of its own and loads them when the game starts.

<p align="center"><img src="mods-page.png" width="480" alt="The Mods page with a place to drop a mod"></p>

- **Works:** plugins as `.dll` or `.asi`, also ones made for ViceHook. When a download brings ViceHook, Silvex keeps the newest one and loads it when a mod needs it.
- **Does not work:** mods that replace files inside the game (`.rpf`), and ones for Windows graphics such as ReShade.
- **Settings** opens the mod's own file. Your changes stay when you add a newer version of the mod.
- After a game, each mod says whether the engine loaded it.

The game must be the version the mod was made for. We tried Boat Overhaul 1.0.0 with ViceHook 0.31.0: both load in the engine outside a game. How it plays has not been tested.

> [!WARNING]
> A mod is a program. It can read the files on your Mac and use the internet, and the engine's network block does not cover it. Add only mods you trust, and back up your saves first.

## Shaders

A new game compiles thousands of shaders on its first run, and new places can add more. Expect low FPS and rough sound until that settles.

- **Load every shader first** builds all of them before the game starts. On a new installation that took about 20 minutes and 4 GB on the test Mac. It happens once for each engine version, shows its progress, and can be skipped or turned off. With less than 8 GB free, Silvex leaves it out.
- **Shaders** shows how many are built, how many are left and about how long that takes.
- **Wait for shaders** shows a small panel until the queue is empty. You can skip it, and compiling continues.
- Finished shaders are kept in `~/Library/Application Support/Silvex/MetalCache`, so later starts are faster. **Back Up** copies them and checks the copy.
- **Open in Finder** shows that folder. **Clean Up…** removes the shaders, and the next Play makes them all again from your game. That takes about as long as the first time.

## Saves and your files

<p align="center"><img src="saves-page.png" width="480" alt="The Saves page with three save files"></p>

**Saves** shows when the game last saved, and keeps copies as `.svx` files (older `.silvex` files still open):

- **Send to a Friend…** writes your progress to one file. Your friend double-clicks it, or drops it on the Saves page, and says yes.
- Before another save takes the place of yours, Silvex keeps a copy of yours. **Play with This** brings it back.
- After each game Silvex keeps a copy by itself, the newest five.
- A file that was damaged or changed on its way is refused, and nothing is touched.
- Only Silvex opens these files. They are sealed, but Silvex is open source, so do not think of that as a lock. They hold the game's saves and nothing about you or your Mac.
- You and your friend need the same version of the game.


- You do not need any saves to play. The game makes its first one as you play.
- **Setup → Saves → Back Up** copies your saves to a new dated folder. Silvex can also do it before each game. Quit the game before you back up.
- Saves are in `~/Library/Application Support/Silvex/Saves`. The first time you play after updating from 1.0, Silvex copies your saves there and leaves the originals in the old engine folder. Keep it until you have loaded a save.
- The picture on the Play page is a frame from your last session. It stays on your Mac, and you can turn it off in **Graphics**.
- Removing a game from Silvex leaves its files alone.

## About Silvex

Open **Setup → About Silvex** (also searchable with `⌘K`) to see the app version, chip, memory, macOS version, runtime status, open-source license (`GPL-3.0-or-later`), and GitHub link.

## Uninstall

**Setup → Uninstall Silvex** moves Silvex, its engine, shaders, mods and settings to the Trash. Your game is not touched. **Keep my saves and backups** is on, so a new installation finds them again. Empty the Trash to free the space.

At the end, a page on [silvexlauncher.com](https://silvexlauncher.com/goodbye) opens and asks why you left. Answering is optional.

## Troubleshooting

| Problem | Try this |
| --- | --- |
| **Lag or broken sound** | Wait until the shader queue is clear, then choose Smooth 1080 |
| **It was smooth at first, then slow** | Heat. Leave Frame rate on **Auto**, keep **Steady play** on Balanced and **Long session** on, and turn ray tracing off |
| **The game hangs** | Click the stop button beside Play. It ends the game and every helper it started |
| **"This is not a Silvex code"** | One letter or number is wrong. The letters I, L, O and U are never used |
| **"There are no saves in this folder"** | Update to 1.2. Versions before it stopped here when a backup before play was on and there was nothing to copy yet |
| **Swimmers, boats or cars drift to one side in water** | Open **Setup** and choose **Update Engine** |
| **Lower FPS than in 1.1** | Update to 1.2.2. Version 1.2 turned on picture fixes that cost frames. They are off now, under **Graphics → Picture fixes** |
| **The game quits, or the Mac swaps** | Close your browser and other large apps, then try Low Memory |
| **Keyboard keys are shown while you play with a controller** | Update to 2.0. For PlayStation symbols, choose **Controls → Button pictures in the game → PlayStation** |
| **The game stops with mods on** | Turn off **Use mods** and play again. If that helps, turn them on one at a time |
| **Controls feel late** | Choose Native 40. Generated frames add delay |
| **Black screen** | See whether the count on the Shaders page changes. If it does not, quit the game and use **Setup → Check Setup** |
| **Trails behind moving things** | Turn off frame generation in Graphics |
| **Presets change nothing** | Press Fn + F10 in the game and set its upscaler, frame generation and scaling to Default |
| **"Silvex can't be opened"** | Version 1.0 could fail like this after installing itself. Download the newest version and drag it to Applications |
| **"Engine setup did not finish. Retry from Setup."** | A mistake in 2.0 on macOS older than 26.4: the engine was built, but Silvex looked for it in the wrong folder. Update to 2.0.1, which finds it without building it again |
| **"The game folder is incomplete"** or **"The title's own DLLs are missing"** | The `.exe` is not beside the rest of the game's files. Put it back in its original folder and choose it there, or extract the whole game again |
| **"The game folder is not complete"** | Some files on the game's own list are missing, or start with the wrong data. Copy or install the whole game again from your own original |
| **Setup stopped** | Open **Setup**, finish any step without a tick, then click the button again. The message says what went wrong, and **Copy Details** copies it for the help group. Your saves stay in place |
| **"Engine source changed"** | Setup never overwrites your edits. Move the engine folder aside, keep it for its saves, and set up again |
| **The game is not accepted**, "is not the game itself" or "too small in memory" | You chose a launcher or an installer. Choose the large `.exe` in the same folder as the `.rpf` files. From 1.2.2 on you can also choose the whole game folder, and Silvex finds it |

Still stuck? [Report a problem](https://github.com/zidhuship/silvex/issues) with your Mac, macOS version, preset and scene. Do not attach game files or saves.

> [!NOTE]
> Issues and pull requests are disabled on this repository for security reasons.
