# Performance on Apple Silicon

What limits the frame rate, what each setting changes, and how to measure it. Figures marked *measured* come from a fanless MacBook Air M5 with 16 GB, sound on. Everything else is a starting point to test.

This page describes the engine that comes with Silvex 1.1 and later. Version 3.5.0 includes engine 1.3-33. Since 1.3-29 the engine has Fine detail, HDR with 3x and 4x, and Quick response with 2x and 3x. If Silvex built the engine on your Mac, you have the previous one: it has 60 Hz frame generation in place of 2x, 3x and 4x.

## What limits the frame rate

- **The game's own CPU work.** The game is made for a console, and Rosetta translates it as it runs. Outdoors, the thread that draws waited for the game for about half of each frame *(measured)*. Less render scale alone does not fix that.
- **Lighting.** Most graphics time goes to the game's lighting and other compute work, spread over dozens of passes. No single one is large *(measured)*.
- **Heat, on a MacBook Air.** It has no fan. If the game renders all it can, the Mac slows down within minutes. Auto holds a MacBook Air to 20 rendered FPS in the game world for that reason. In the same story scene, 60 to 110 seconds after the first picture, a limit of 20 showed 29 to 39 FPS and a limit of 30 showed 24 to 29 *(measured, one run each)*. The intro and menus get no generated frames, so they run at 30.
- **Memory.** The game uses about 11 GB *(measured)*. About half of that is the memory the game expects to find in the console, which Silvex cannot make smaller. Close other large apps on a 16 GB Mac.

| Setting | Rendered FPS | Shown FPS | Cost |
| --- | --- | --- | --- |
| Lower render scale | Up when the GPU is the limit | Up with it | Softer picture |
| Lighter traffic and crowds | Up when the CPU is the limit | Up with it | Emptier streets |
| 2x, 3x or 4x frame generation | Slightly down | Up to 2, 3 or 4 times the rendered FPS | About one rendered frame of delay |
| Water on High or Ultra | Down when the GPU is the limit | Down with it | Ultra took about 46 ms of graphics time a frame where Standard took 35 to 37, in one story scene *(measured)* |
| Sharp full screen off | Slightly up | Up with it | Softer picture on a Retina display |

## How a frame reaches your display

1. The game renders a small picture, such as 864 × 480.
2. MetalFX Temporal rebuilds it at 1920 × 1080 from several frames.
3. Frame generation makes the pictures in between, from the motion the game reports.
4. MetalFX Spatial enlarges the result to every pixel of the display. This is **Sharp full screen** in Graphics. With it off, macOS stretches 1080 lines over the display.

## What changed in 3.5.0

Launcher and launch-script tuning on top of engine `1.3-33`. **These 3.5.0 defaults have not been formally re-measured in long play yet.**

- **Universal `<= 16 GB` Apple Silicon caps:** lower-contention worker, compiler, and heap settings (`SVX_MSC_WORKERS=3`, `SVX_PREWARM_JOBS=4`, `SVX_SUBRENDER_WORKERS=6`, `SVX_HEAP_SYNC_THREADS=2`, `SVX_HEAP_FAST_SKIP=1`, `SVX_ELASTIC_STREAM_BUDGET=1`, `SVX_ELASTIC_CUT_MB=768`, `SVX_METAL_BUF_HEAP_MB=64`, `SVX_GRAPHICS_BUDGET_MS=250`, `SVX_COMPUTE_BUDGET_MS=250`, `SVX_EARLY_CACHED=1`, `SVX_METAL_CUT_WAITS=1`, `SVX_METAL_HITCH_MS=0`).
- **Apple M5 (`1010`) 16 GB Air profile:** automatically selects `SVX_SET=m5-16gb-air`, sets `SVX_MTL4_QUEUE_RECOVERY=1` and `SVX_METALFX_FG_HITCH_SKIP=1`, uses `SVX_METALFX_FG_FLOW_DIV=4` and `SVX_LAMP_SHADOWS=2/33.3` on Smooth 1080 and Low Memory, and caps `SVX_DSTORAGE_MEMCACHE_MB=256` on Low Memory.
- **Apple M3/M4 (`1009`) stability:** sets `SVX_MTL4_ALIAS_VISIBILITY=0`.
- **Steady Play memory response:** `35 s` normal low-memory step-down and `10 s` emergency step-down under severe pressure (`pressed && free < 5%`).
- **Display & image options:** `16:10` (`1728x1080`) and `21:9` (`2560x1080`, `3440x1440`) outputs, **Scenery flicker fix** (`SILVEX_FLICKER_FIX=1`), and **Brighter shadows** (`SILVEX_BRIGHT_SHADOWS=1`).

## What changed in 2.4

Engine 1.3-19. This is the Silvex Engine, our own and open source. [NOTICE](../NOTICE) has its history and credits. Among other things it keeps one copy of each graphics program in memory and not two, and checks where the game writes much faster. **None of this has been measured in a game yet.**

**Quick response.** Until now 3x and 4x made their frames between two real ones. That needs the later one to be done first, and it then waited until the made ones were shown. It now shows a real frame at once and predicts the pictures after it from its own motion, until the next real one is done. In the engine's own present, with 100 ms from frame to frame and next to no graphics work, a real frame went to the screen 43 ms after the title handed it over before, and 2 to 3 ms now. The time the game itself needs for a frame stays, and it is most of the delay on a warm MacBook Air.

**2x and 3x.** From engine 1.3-21 the same works there, with one or two made frames for each real one. Each is made for the refresh it will be seen at, and one the screen has no refresh for is left out: 3x at 30 rendered frames on a 60 Hz screen makes one, not two. In a test with 100 ms a frame, the engine handed a real frame of 3x to the screen after 2 ms, where it took 32 ms before *(measured, not in a game)*. It is on with 3x. With 2x it is off, because MetalFX makes its one frame between two real ones with cleaner edges.

What it costs is certainty. On a made-up scene with known pictures, half a frame ahead: 32 dB against the true picture, where holding the last frame gave 23 dB. Frames between two real ones came to 39 dB there. A made picture takes 0.8 ms of graphics time at 1080p on a MacBook Air M5. The effect in the game has not been measured. The session log now has the time from the game to the screen for every minute.

It is now on with every 4x set, not only Steady 40. In a 9-minute session with it off, the way to the screen took 25 to 167 ms *(measured, averages of a minute)*. The effect of having it on has not been measured in the game.

**A choice of upscaler.** See [Upscalers](#upscalers).

**As sharp as the real frames.** A frame made ahead was read from the real one with a plain average of four pixels, which left it softer. From engine 1.3-25 it is read more sharply. In a made-up 1080p scene with fine texture, made frames had 93 to 99 % of the true picture's sharpness in most cases, and now have 97 to 102 %. How close they come to the true picture is otherwise the same. Each takes 1.04 ms of graphics time on a MacBook Air M5, against 0.87 ms. This was measured without the game.

**Black pieces behind moving things.** Text on the screen is kept in its place in made frames. Until engine 1.3-22 a pixel counted as text when it looked the same in two frames, and a dark door or fence that passes does that by chance, so pieces of it stayed behind. Now it has to stand still in three real frames. On a made-up scene with a mesh and thin posts, the pixels that are clearly wrong half a frame ahead went from 2.6, 2.5 and 4.0 % (slow, medium, very fast) to 0.8, 1.1 and 3.2 % *(measured, not in a game)*. Text that has just appeared can shake for its first three real frames.

**Frames at their own time.** 3x and 4x used to space their frames evenly between two rendered ones. A 60 Hz screen often cannot show them evenly: at 12 rendered frames and 3x, one picture stays for one refresh and the next for two, so even motion looked uneven. Each picture now shows the moment it is on screen for.

**Measured by macOS.** `metalperftrace collect --last 20m` reads the times at which frames of the last minutes really reached the screen. For a session with Steady 40 on engine 1.3-17 it had 39.4 a second over all, but 52 while the Mac was cool and 40 once it was warm: one more picture was made whenever none was waiting. Without Quick response the count now follows the time that really passed.

**Steady 40.** The engine makes as many frames as 40 a second take. In a calculation with 7 to 20 rendered frames a second, the average is 40 every time. Below 7 the engine reaches its limit of nine made frames. Steady 40 also sets two of the engine's switches for Macs where the processor is the limit. Their effect on a MacBook Air has not been measured. It does not make the game itself much faster, and controls still follow the rendered frames.

**Text stays whole.** Made frames move the picture with the world, which tore letters and the map when they could not be taken apart from it. In the engine's own test with letters over a moving picture, 100 % of their pixels were wrong before and none now, on Metal 3 and Metal 4.

The first version of that, in engine 1.3-15, took dark or slowly moving parts of the world for text now and then, and held them still for a moment. On a real picture moved like a camera pan, up to 160 pixels of a made frame were wrong. It now also asks whether moving with the world would explain a pixel, and none are.

**Who gets the fast cores.** A MacBook Air has four, and so does every other Mac with a base chip. The game asks for its 13 job threads to run ahead of nearly everything, so they took all four while the few threads that every frame passes through waited. On these Macs, Silvex now starts the engine with `SVX_THREAD_ORDER=1`, which turns that order around. In the engine's own stand-in for a busy frame on an M5: 73 ms in place of 81 *(measured, without the game)*. The gain in the game has not been measured. `SVX_THREAD_ORDER=0` turns it off.

**One session, measured.** Quality 1080 with 4x on the MacBook Air M5, open world, minutes 4 to 6 on engine 1.3-15: 8.8 to 9.5 rendered FPS, 48 to 52 on screen, at macOS's thermal pressure level 2. A rendered frame took about 120 ms, and the graphics chip worked for about 50 of them. So the processor and the heat are the limit there. A session on engine 1.3-14 with the same settings gave 8 to 10.

**Steady 40, one session.** At 864 × 480 on engine 1.3-15, minutes 4 and 5 in the open world: 8.6 and 9.9 rendered FPS, 42 and 45 on screen, at the same thermal pressure. Later a rendered frame took 88 ms, 38 of them on the graphics chip. The two sessions were not in the same places, so the difference is not proof. Two pauses of 0.5 and 0.7 seconds were in it as well. It has since moved to 960 × 544, which has not been measured.

We also wrote a frame maker of our own and compared it with the engine's on a made-up scene. The engine's was better on the world, by 38.5 dB against 37.5 dB, so it stays. Ours was much better on text (25 to 36 dB against 7 to 15 dB), so that part went in.

## Best picture

For a MacBook Air M5: **Graphics → MacBook Air M5 → Best picture**. The aim is the finest picture at 35 to 40 frames a second on screen, not more frames. **We have not measured it in a game yet.**

| Setting | Value | Why |
| --- | --- | --- |
| Resolution, Render scale | 1080p, 66% (1264 × 720) | The most the game can render. In the last session at 864 × 480 a frame took about 105 ms, 48 of them on the graphics chip *(measured)*, so there is room for a finer one |
| Upscaler | MetalFX | Closest to the true picture in our test |
| Fine detail, Sharpness | On, 25 | See below |
| Steady edges, Smooth light and shade | On | Fewer blinking wires, less grain |
| View distance | 50% | Steady 40 has 30% |
| Traffic, Crowds | 15% | These cost processor time, which is what is short |
| Frame generation | 4x Smart, 40 a second | The real frame goes to the screen first, then the made ones |
| Background blur, Heat haze | Off | They soften the picture |
| Screen scaling | Edge | Sharper than MetalFX's, for half the time |

If the Mac gets hot, **Steady play** makes the world lighter by itself. For fewer pauses, use Steady 40.

**HDR** is a switch of its own on the same page. The game then draws its HDR10 picture. Highlights are rolled off into what the screen can show at that moment, and the map and text stay at normal white. The built-in screen of a MacBook Air has no room above white at full brightness, and at most twice white when it is dimmed. With HDR on, the last step to the screen is MetalFX's, not Edge.

## Fine detail

MetalFX builds a full picture from several small ones, and leaves thin lines and textures a little soft. Plain sharpening makes everything harder. Fine detail looks at the 5 × 5 pixels around each one, sees which way an edge runs, and uses weights made for that case. The weights come from shapes and letters that our own program draws, with no game pictures in them. `tools/macos/detail/train.sh` in the engine's source makes them again.

| After MetalFX | Beside the true picture | Edges, 1 is as sharp as the true ones | Graphics time for a real frame |
| --- | --- | --- | --- |
| Sharpening, as before | 32.9 dB | 0.75 | 0.2 ms |
| **Fine detail** | 33.4 dB | 0.86 | 0.7 ms |

*Measured* on made-up scenes and still pictures that were not used for the weights, 864 × 486 and 1114 × 626 to 1080p to 2940 × 1654, MacBook Air M5. **Not from a game.** The cost: what still changes between two frames of a still picture grows by 7 to 20%. Turn it off in Graphics → **Fine detail**, or with `SILVEX_FINE_DETAIL=0`.

## Upscalers

The game calls its upscaler once in every real frame. Silvex's engine answers that call with the method you choose:

| Method | `SILVEX_UPSCALER` | Still | Moving | Graphics time |
| --- | --- | --- | --- | --- |
| **MetalFX**, the default | `metalfx` | 29.9 dB | 26.3 dB | 0.5 ms |
| FSR 3.1, from several frames | `fsr3` | 24.9 dB | 23.6 dB | 2.0 ms |
| FSR 1, from one frame | `fsr1` | 22.4 dB | 22.7 dB | 0.6 ms |
| Bicubic | `bicubic` | 22.8 dB | 23.1 dB | 0.6 ms |
| Bilinear | `bilinear` | 22.8 dB | 23.2 dB | 0.15 ms |

*Measured* on a made-up scene with a known true picture, 864 × 486 to 1080p, MacBook Air M5. **Not from a game.** So on this Mac, FSR 3.1 is no way to more frames. It is there to compare, and for scenes where MetalFX leaves trails.

**How to choose.** Graphics → **Upscaler** and **Extra sharpening** (AMD's CAS). Both, and Fine detail, also change while the game runs, within about a second. From Terminal: `SILVEX_UPSCALER=fsr3 SILVEX_CAS=1` for the start, and lines such as `up=fsr1`, `cas=0` or `detail=0` in the file that `SILVEX_LIVE` names. The session log has a line for each change.

**Quality presets.** Graphics → **Upscaling quality** sets the render scale, for any of the methods. This one needs a new start of the game.

| Preset | Render scale | Rendered for 1080p | FSR 3.1, moving | Bilinear, moving |
| --- | --- | --- | --- | --- |
| Quality | 66% | 1280 × 720 | 26.1 dB | 25.3 dB |
| Balanced | 59% | 1129 × 635 | 25.2 dB | 24.7 dB |
| Performance | 50% | 960 × 540 | 24.7 dB | 24.1 dB |
| Ultra Performance | 33% | 640 × 360 | 23.0 dB | 21.9 dB |

The rendered sizes are those of the test. The game rounds to multiples of 16. Ultra Performance needs frame generation off or at 2x, because 3x and 4x need 43% or more.

**Where it stands in a frame.** Game render → upscale → bloom, text and tone → the real frame takes its screen texture → made frames, from that same picture. The upscale is part of the game's own graphics work, so the present step, the order in which screen textures are taken and the display thread are as they were.

**Which frame generation is in use.** Always the engine's own: predictions every 25 ms with Quick response on at 40 a second, pictures between two real frames with it off. FSR 3's frame generation is left out. It makes the picture between two real frames, so the newer one would wait again.

**What the engine gives it each frame.** Colour, depth, motion, exposure if the game has one, the reactive mask, jitter, motion scale, pre-exposure, sharpness, the reset flag, camera planes and frame time. The game already handed over all of them, so nothing new is read from it.

**Time to the screen.** With the picture ready, a real frame reaches the screen 3 ms after the present, as before. With the upscale to 2560 × 1440 right in front of it, 7 ms with MetalFX and 10 ms with FSR 3.1 *(measured in the engine's own test, without a game)*.

**Limits.** The choice works on the engine's Metal 4 path, which macOS 26 and newer use. On Metal 3 it stays MetalFX. FSR 3.1 uses about 45 MB more graphics memory at 1080p, and gives it back when you change away. It is a translation of AMD's shaders to Metal, not AMD's own build.

Run the tests from the engine source: `tools/macos/tests/upscale.sh` and `tools/macos/tests/fg-multi.sh upscale`.

## What changed in 2.3

Engine 1.3-14. Every number in this section comes from the engine's own programs on made-up pictures, on a MacBook Air M5 with 8 graphics cores, **not from a game**. Run it yourself with `tools/macos/bench/shown-frame-cost.sh` in the engine source.

**The last step to the screen costs half.** Each picture you see, made ones too, is enlarged from 1080p to the display. With 12 rendered and 48 made frames a second at 2940 × 1653:

| Screen scaling | Graphics time in each second | Close to a sharp original |
| --- | --- | --- |
| MetalFX, the default until 2.2 | 71 ms | 25.3 dB |
| **Edge**, the default now | 35 ms | 25.7 dB |
| Simple | 12 ms | 23.9 dB |

That gives about 3.5 % of the graphics chip's time back. Where the graphics chip is the limit, expect rendered FPS to rise by about as much, and no more. Making the 48 frames takes another 19 ms, and copying all 60 to the screen 6 ms.

**Steady play acts earlier.** It used to wait until the game ran at under 60 % of its limit. Now it also reads the graphics time of each rendered frame and macOS's own thermal pressure. When the Mac is warm, the game is a tenth behind and frames take 15 % longer than they did at that level, it takes one small step. There are four steps instead of two, and from the second on the scaling gets cheaper too. A step that changes nothing is not followed by another until the Mac gets hotter. The effect on speed in the game has not been measured.

**Figures kept apart.** The counter in the game shows the frames you see, the real ones, how many for each, and the time from the game's present to your screen. **Benchmark** shows rendered FPS, FPS on screen, 1% low, that delay, graphics time for each frame and heat.

**Fixed:** the Edge filter made a wrong picture with 3x and 4x, so nobody should have used it before. The app showed 832 × 464 for Smooth 1080 on a MacBook Air, but the launcher always rendered 864 × 480 there, because 3x and 4x need it.

### FSR 4

The engine can use AMD's FSR 4 in place of MetalFX's upscaler. Silvex does not include it: it needs AMD's model, which comes from their driver and which Silvex has no right to hand out. It is also slower. The engine's notes have 2.1 ms a frame against 0.4 ms for MetalFX on an M3 Max.

The engine carries a script that downloads and builds it on your Mac. It needs Xcode with the Metal toolchain and a MinGW compiler. Read `tools/macos/fsr4/README.md` in the engine folder first. Once it is built, **Graphics → FSR 4** appears. An engine update removes it, because it belongs to one engine version.

## What changed in 2.2

2.0 shipped engine 1.3-8. On a MacBook Air M5 a session with it averaged 17 rendered and 39 shown FPS over 164 seconds, menus included, with a limit of 15 and 4x. Engine 1.3-13 works on what held it back:

- **3x and 4x have a thread of their own.** A window has three pictures to draw into. The engine used to stand still in every frame until the screen had shown an earlier one, and the graphics chip idled with it.
- **4x fills the screen.** It makes as many frames as the display has room for, not always three, so a slow moment no longer shows as one.
- **Lamp shadows follow the graphics time**: 3 new ones a frame at least, 12 as the game has it, and all of them while a frame takes under 28 ms.
- **Less processor time** in two chores of the engine, descriptor slots and cache sweeps.
- **Lighter shader code** from additional clean-up passes.

The launcher adds **Steady play** and **Long session**, turns motion blur off, and ends Wine helpers that stay behind after a session. Wine runs those from a temporary folder, so earlier versions did not find them. Four left over from test copies were still using about 7 % of one processor core on the test Mac, two days later.

*Measured on a hot MacBook Air M5, 4x, engine 1.3-13:*

| | Rendered FPS | Shown FPS |
| --- | --- | --- |
| Smooth 1080 with picture fixes | 8.3 | |
| Long session | 9.5 | 54 |

## Measured

Smooth 1080 with 2x and Auto, version 1.1, on a MacBook Air M5 with 16 GB:

| Scene | Rendered FPS | Shown FPS |
| --- | --- | --- |
| Story scenes | About 19.5 | About 39 |
| Open world | 11 to 16 | 22 to 31 |
| Worst 30 seconds, while new shaders were built | 7.5 | 14 |

One session of about five minutes, warm Mac, before Sharp full screen was added. No gap in the sound was longer than 44 ms. In later runs with the display locked, Sharp full screen added about 3 ms of graphics time a frame.

Low Memory lowers the load on the graphics chip more than it lowers memory. In the city the game still used about 10.4 GiB of graphics memory, against 10.3 to 11.2 GiB for Smooth 1080 *(measured on the engine built from source)*. The game stayed within its smaller texture budget, so some textures may look plainer.

### Frame timing on the engine built from source

Every picture has a time to appear, and a thread waits for it. While the game ran, an ordinary wait on that thread ended 3.1 ms late in the middle case and up to 7.6 ms late. Waiting early and then spinning was worse: up to 91 ms late, because macOS pushes a thread aside that keeps spinning. A real-time wait was never more than 0.05 ms late, so the patches use that *(measured)*.

With the screen locked or the window covered nothing paces the display thread. It drew up to 400 pictures a second for nobody. It now stays near the refresh rate.

These did not help, and are left as they were: smaller texture and buffer heaps, giving back idle memory, leaving out the largest texture level, and running the game's background threads later. Memory stayed at about 11 GB with each of them.

Every preset was also played for about 85 seconds in version 1.2, into the same story scene, with the display locked. Rendered FPS near the end: Native 40 16, Quality 1080 13 to 14, Detail 1080 at 3x 12 (36 shown). None of them stopped. 4x has not been measured. All presets use `RAYS=0`. `SILVEX_RAYS=1` turns hardware rays on.

## Launch from Terminal

The launcher sets every engine value for a preset and checks it. Smooth 1080 is number 2:

```bash
SILVEX_FULLSCREEN=1 "/Applications/Silvex.app/Contents/Resources/Play Silvex.command" 2 "/path/to/your game.exe"
```

Native 40 is 6, Quality 1080 is 8, Detail 1080 is 9 and Low Memory is 10. Those are the numbers the app uses. Typed without `SILVEX_SAVED_ID=1`, 1 to 5 are the presets in the order the README lists them. These override a preset:

| Variable | Values | Meaning |
| --- | --- | --- |
| `SILVEX_OUTPUT` | `1280x720`, `1664x936`, `1728x1080`, `1920x1080`, `2560x1080`, `2560x1440`, `3440x1440`, `3840x2160` | Output size. Includes `16:10` and `21:9` ultrawide modes from 3.5.0. 1440p and 4K run the game with the engine's larger profile and are meant for an M3 Pro or better with 24 GB. We have not measured them in a game |
| `SILVEX_UPSCALER_MODE` | `quality`, `balanced`, `performance` | Render size at 1440p and 4K: 67, 58 or 50%. `balanced` by default. `SILVEX_SCALE` wins over it |
| `SILVEX_DSTORAGE_MEMCACHE_MB` | 1 to 8192 | Game files kept in memory at 1440p and 4K. 256 below 34 GB of memory, 1024 above |
| `SILVEX_SCALE` | 40 to 100 | Render scale in percent. Held to what the game can start with: 66 at 1080p, 76 at 936p and 100 at 720p, or 62, 71 and 92 with Ultra water *(measured)*. 100 at 1440p and 66 at 4K, the engine's own limit |
| `SILVEX_SHARP` | 0 to 100 | MetalFX sharpness |
| `SILVEX_FG` | 0, 1 | Frame generation |
| `SILVEX_WATER` | 0, 1, 2 | Standard, High or Ultra water |
| `SILVEX_DRAW` | 20 to 150 | View distance in percent |
| `SILVEX_TRAFFIC`, `SILVEX_CROWD` | 0 to 150 | Traffic and crowds in percent |
| `SILVEX_FG_MULTIPLIER` | 2, 3, 4 | Frames shown for each rendered one |
| `SILVEX_PRESENT_HZ` | 0, 15, 20, 24, 30, 40, 60 | Most rendered FPS. 0 is Auto |
| `SILVEX_SCREEN_SCALE` | 0, 1 | MetalFX up to the display's own pixels |
| `SILVEX_LIGHT_WORLD` | 0, 1 | Less traffic, fewer people, shorter view |
| `SILVEX_FG_METHOD` | `flow`, `fast`, `motion`, `metalfx` | How generated frames are made. `flow` is Smart |
| `SILVEX_STEADY_EDGES`, `SILVEX_SMOOTH_LIGHT`, `SILVEX_SMOOTH_GLASS` | 0, 1 | Picture fixes. 0 by default, because they cost frames |
| `SILVEX_SCREEN_BLUR`, `SILVEX_DARK_CORNERS`, `SILVEX_HEAT_HAZE` | 0, 1 | The game's screen effects. 1 by default |
| `SILVEX_MOTION_BLUR`, `SILVEX_AIM_SHADE` | 0, 1 | Motion blur, and a darker picture while aiming. 0 by default |
| `SILVEX_SCALING` | `edge`, `metalfx`, `linear` | How the picture is enlarged to the display. `linear` is Simple |
| `SILVEX_FSR4` | 0, 1 | FSR 4, where you built it. 0 by default |
| `SILVEX_RAYS` | 0, 1 | Hardware ray tracing. 0 by default. The engine caps its position pool at 256 MB below 24 GB of memory. Its shaders are made once and kept beside the others |
| `SILVEX_PLANTS`, `SILVEX_LIGHTING` | 0, 1 | Levels above the game's own. 0 by default |
| `SILVEX_TITLE` | Text | The name in the game window's title bar |
| `SILVEX_FLICKER_FIX` | 0, 1 | Waits for culling before draw (`SVX_WAIT_FOR_CULL=1`) to reduce distant scenery flicker |
| `SILVEX_BRIGHT_SHADOWS` | 0, 1 | Raises ambient shadow floors (`SVX_AMBIENT_FLOOR=0.34`, `SVX_AMBIENT_REFLECT_FLOOR=0.22`) |
| `SILVEX_AUDIO_CUSHION_MS` | 0, 10 to 100 | Sound buffer. 60 by default |

With ray tracing on, the engine keeps a copy of the game's triangles. From engine 1.3-26 on, an M5 makes many of these copies in one step. For 90 shapes of 513 triangles on a MacBook Air M5, that took 18 µs of graphics time in place of 55, and 7 µs of processor time in place of 45, with the same result to the byte. That is a small part of a frame, and it has not been measured in a game. `SVX_RT_POS_TILES=0` turns it off.

For ray tracing with the sharpest picture, as **Sharp ray tracing** sets it:

```bash
SILVEX_RAYS=1 SILVEX_FULLSCREEN=1 SILVEX_SCALE=66 SILVEX_SHARP=58 SILVEX_FG=1 SILVEX_FG_MULTIPLIER=2 SILVEX_FG_METHOD=flow SILVEX_STEADY_EDGES=1 SILVEX_SCREEN_BLUR=0 SILVEX_HEAT_HAZE=0 SILVEX_LIGHT_WORLD=1 SILVEX_DARK_CORNERS=0 "/Applications/Silvex.app/Contents/Resources/Play Silvex.command" 2 "/path/to/your game.exe"
```

In the game's own settings, gamma 30 is the original brightness, and 8x anisotropic filtering keeps roads crisp at almost no cost. Silvex does not change either.

The engine keeps the choices of its F10 menu in `settings.ini`, next to your saves. A choice made there wins over Silvex. Set it to Default to give it back.

## Measure

1. Restart the game, wait until **Shaders** shows a clear queue, then play the same route for three minutes before you measure. A cool Mac flatters every setting.
2. Open **Graphics → Benchmark**, choose 60 seconds, press **Start Test** and drive the same streets again. Repeat three times.
3. Compare **rendered** FPS between settings. Shown FPS includes generated frames.
4. Keep a change if rendered FPS rises in all three runs, the 1% low does not fall, and the sound does not break.
5. Keep the display on. A locked Mac does less work, so its figures do not compare with normal play.

## If it does not run well

1. Choose **Smooth 1080** and leave Frame rate on **Auto**.
2. Set **World detail** to **Light** and **Water detail** to **Standard**.
3. Turn off **Sharp full screen**, then lower the output to 936p or 720p.
4. If controls feel late, choose **Native 40**. Generated frames add delay.
