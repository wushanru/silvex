# What is inside Silvex

In December 2026, security writers looked at Silvex and asked fair questions about the download. This page goes through what they found, says where they are right, and shows how to check each point yourself.

## The short version

- Silvex has no password prompt, no background service, no analytics and no game files.
- The launcher connects to the internet only on your click: **Check for Updates**, **Install Update**, or when you paste a custom `EngineManifest` URL in **Bottles** and click install. Until version 2.3 it could not connect at all.
- Apple has **not** notarized Silvex. The warning macOS shows is correct, not a mistake.
- The fake game download in the news is a different thing, from a different website. Only download Silvex from [this project's releases](https://github.com/zidhuship/silvex/releases).

## What Gridinsoft reported

Gridinsoft tested version 1.2.3 without an internet connection and published an article on December 25, 2026.

| They found | What it means |
| --- | --- |
| The disk image is mostly one file, `Engine.tar.xz` | True. That is the engine that runs your game, packed so the download stays near 50 MB. [What is in it](#the-engine-file) |
| No copy of the game inside | True. You bring your own |
| An ad hoc signature, with no Apple Team ID | True. An ad hoc signature shows whether a file inside the app was changed. It does **not** prove who made it |
| Not notarized, so macOS blocks the first start | True. Notarization needs a paid Apple developer account, which this project does not have |
| Text about Downloads, Documents and Desktop in the app's settings | macOS shows that text when an app opens a file in one of those folders. Silvex needs it because that is where most people keep their game. It does not search those folders |
| No password prompt, no Full Disk Access request, nothing added to LaunchAgents or LaunchDaemons | True for 1.2.3, and still true in 3.5.0 |
| A renamed text file was refused as a game | True. Silvex checks the PE header of the program you choose (from 3.5.0, **Console Game** validates console builds while **Windows Game** accepts 32-bit `i386` and 64-bit `x86_64` Windows `.exe` files into **Bottles**) |
| They could not say what Silvex does online | A fair limit of an offline test. [The answer is below](#does-it-send-anything) |
| A program run through Wine can reach files on your Mac | True, and the most important point on this page. [More below](#the-real-risk) |

The article also asks about WhaleRAT, a separate Android project. Nothing from it is in Silvex, and Gridinsoft found no sign of it either.

WindowsForum ran a story on the same two subjects: the missing notarization, and the separate fake download.

## The fake download

Gridinsoft describes a scam page that pretended to offer the game for Mac and installed software that steals data. It says that page is unrelated to Silvex and was reported five days before this repository appeared.

How to tell the difference:

- Silvex comes only from `github.com/zidhuship/silvex`.
- Silvex never offers you the game.
- To install it, you drag an app to Applications. **No step of the normal setup asks for your Mac password or tells you to paste a command from a website into Terminal.** The one exception is Rosetta: Silvex can copy Apple's own command, `softwareupdate --install-rosetta`, if your Mac does not have it yet.

If you ran something from another site, that is not Silvex, and removing Silvex will not help. Disconnect that Mac, change your passwords from another device, and get help from someone you trust.

## The engine file

`Engine.tar.xz` holds the Silvex Engine (`engine-1.3-33` in Silvex 3.5.0): our game loader and graphics bridge, together with Wine and a few open source libraries. [NOTICE](../NOTICE) names each of them with its license. The source is in the [engine branch](https://github.com/zidhuship/silvex/tree/engine), and the source of each released engine is on the [releases page](https://github.com/zidhuship/silvex/releases).

Silvex compares the file with the checksum in `Engine.txt`, then unpacks it to `~/Library/Application Support/Silvex/Engines`. **Bottles** prefixes live under `~/Library/Application Support/Silvex/Bottles`, with optional **Folder Drives** or APFS `.sparsebundle` **APFS Drives** you allot. Apple's Game Porting Toolkit is not included, because only Apple may hand it out.

You can list what is in it without running anything:

```bash
tar -tJf /Applications/Silvex.app/Contents/Resources/Engine.tar.xz | less
```

## Does it send anything

- **The launcher:** nothing about you. **Check for Updates** asks `api.github.com` for the newest release, and **Install Update** downloads `Silvex.dmg` from this project on GitHub. Installing a custom **EngineManifest** URL in **Bottles** downloads only from the URL you enter and checks its SHA-256 before unpacking. Every one of these needs your click. The update request says "Silvex" and nothing else, though GitHub sees your IP address as any website does. Downloads are compared with their SHA-256 checksums before anything is replaced or unpacked. That proves the file matches what was listed, not who made it.
- **The game:** the engine answers a game's Windows network calls as if the network cable were unplugged. Only connections inside your own Mac work. **Mods are not covered by this**: a mod you add can use the internet.
- **On macOS 15 to 26.3:** the ready-built engine needs macOS 26.4, so there Silvex downloads source code and build tools to build an older one. It asks before it starts.

To watch it yourself, use a firewall app such as LuLu or Little Snitch, or run this while Silvex is open. No output means no connections:

```bash
lsof -nP -i -a -p "$(pgrep -x Silvex)"
```

## The real risk

Silvex runs a console build or Windows `.exe` program that **you** choose (including inside **Bottles** from 3.5.0), and that program can read and change files your account can reach. The network block is made for console games. It is not a security wall against a harmful program.

So the question is less "is Silvex safe" than "where did this game copy come from". Use only your own copy of a game or app you are entitled to. If somebody sends you Silvex and a game together, do not run it.

## Check your download

Each release lists its checksums in `SHA256SUMS.txt`. From version 2.4.0 on, GitHub Actions builds `Silvex.dmg`, runs `codesign --verify --deep --strict --verbose=2`, and confirms `Signature=adhoc` before publishing. Compare the checksum with your file:

```bash
shasum -a 256 ~/Downloads/Silvex.dmg
codesign --verify --deep --strict /Applications/Silvex.app
```

See how the app is signed:

```bash
codesign -dv --verbose=2 /Applications/Silvex.app
```

If you would rather not trust a ready-made app, [build it yourself](../README.md#build-silvex). If you do not want to go past Apple's warning, that is a sensible choice too.

## Remove everything

Quit Silvex, then delete the app from Applications and this folder. **Your saves are inside it**, so copy `Saves` first if you want to keep them:

```text
~/Library/Application Support/Silvex
```

Found something that looks wrong? Please [open an issue](https://github.com/zidhuship/silvex/issues).
