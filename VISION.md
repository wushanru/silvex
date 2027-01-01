# The Silvex vision

Silvex wants to be a simple way to play a game you own on an Apple Silicon Mac. It is made by one person, [Sidharth S](https://github.com/zidhuship), and it is still young.

## What we want

- **Easy to use.** Install the engine, add your game, press Play. No Terminal needed on a recent Mac.
- **Smooth on a normal Mac.** Not only on the most expensive one. A MacBook Air has no fan, so heat matters as much as speed.
- **Open source.** Silvex runs on the Silvex Engine, which we develop and build ourselves. [NOTICE](NOTICE) has its history and credits. The code is free to read, change and share under GPL-3.0.
- **Private.** No account and no analytics.
- **Honest.** We say what we measured, and we say what we did not test.

## What we will not do

- Give you a game, or tell you where to download one. You bring your own copy.
- Ask for your Mac password inside Silvex.
- Go online without your click.
- Count made frames as real speed. Frame generation makes motion look smoother. It does not make the game itself faster.

## Where we are today

- Version **3.5.0** supports both **Console Games** and **32-bit / 64-bit Windows games & apps (`.exe`)** through **Bottles**, with virtual storage allotment, 16 GB / M5 Air tuning, ultrawide output modes, scenery flicker fix, brighter shadows, and Engine Diagnostics.
- It works, but it is not finished. Expect bugs, and not every Windows title works yet.
- On a MacBook Air the game itself draws far fewer than 60 pictures a second. The rest are made by the engine.
- Some newer parts, such as the upscalers, mods, Steam Link, ultrawide modes, and 3.5.0 tuning defaults, have not been formally measured in long play yet.

## Why is the DMG not signed?

**Short answer:** signing the way Apple wants needs a paid Apple Developer account, which costs [US$99 a year](https://developer.apple.com/programs/). This project does not have one.

Apple's way has two parts:

1. **Signing** with a Developer ID. This shows who made the app.
2. **Notarizing.** Apple's computers scan the app for known malware. It is an automatic scan, not a person reading the code.

Silvex has neither. It only has an "ad hoc" signature. That can show that a file in the app was damaged or changed, but **it does not prove who made it**.

So the warning macOS shows is correct. Apple is telling you that it has not checked this app. It does not say that it found malware, and it does not say that the app is safe.

We have not sent Silvex to Apple, so we do not know if it would pass.

## Is it malware?

We did not put any malware in it. But you should not believe that only because we say so. Here is what speaks for it and against it.

**Reasons to worry**

- Apple has not checked it.
- Some antivirus scanners show a warning. Version **3.5.0** has passed our automated CI tests (40/40), SHA-256 verification, ad hoc signature verification, and local static source audit, but **no external VirusTotal scan has been uploaded or recorded for 3.5.0 yet** ([details](SECURITY.md)). For version 2.4.1 it is [2 of 43](https://www.virustotal.com/gui/file/a0d502cdafdd5f75fec9a1380807a7e680e0f7b169a3948b9e6a770deaf9100d), with 20 more that gave no answer. For 2.4.0 it was [4 of 60](https://www.virustotal.com/gui/file/1df1b74e40d87866e8853efb9445c3f322043fe5270ca693ef959b71d0289f66), and for 2.0 it was 7 of 59. We found [one small Wine tool](SECURITY.md) that set off warnings and left it out of 2.4.1. Other ordinary Wine files still set some off, and we keep those because games may need them. We think these are false alarms, but only the antivirus companies can confirm that.
- Nobody independent has audited it.
- The engine is built on the maker's own Mac, not in public. You can read its source, but nobody else has yet confirmed that the ready-built file matches it.
- Silvex runs Windows programs. A bad game copy or a bad mod can read and change your files. Silvex cannot protect you from that.
- Scammers have used the same game's name for real malware on other websites.

**What you can check**

- The source code of the app and the engine is public.
- From version 2.4.0 on, GitHub builds the disk image from this code, and anyone can read [the log](https://github.com/zidhuship/silvex/actions). The engine inside is added ready built, and its checksum is compared.
- Silvex asks for no password and adds nothing that keeps running in the background.
- It goes online only when you click **Check for Updates**, **Install Update**, or install a custom **EngineManifest** URL you entered in **Bottles**. On macOS older than 26.4, setup also downloads source code and build tools, and asks first.
- The engine stops the game from using the internet. Mods are not covered.

More detail: [What is inside Silvex](docs/breakdown.md) and [Is Silvex safe?](SECURITY.md)

## What should I do?

- Download it only from [github.com/zidhuship/silvex](https://github.com/zidhuship/silvex/releases).
- Use only your own copy of the game, and only mods you trust.
- Compare the checksum, or [build it yourself](README.md#build-silvex).
- If you are not sure, do not install it. That is a sensible choice.

## What would make it better

These are goals, not promises, and they have no date:

- A paid Apple Developer account, so Silvex can be signed and sent to Apple for notarizing.
- Building the engine in public too, not only the app.
- A check by someone who does not work on Silvex.

Found something that looks wrong? [Open an issue](https://github.com/zidhuship/silvex/issues).
