# Is Silvex safe?

Some antivirus scanners show a warning for the Silvex disk image. We looked into it, and we believe it is a false alarm. This page explains what sets it off, what we checked, and what we could not confirm.

## Version 3.5.0

**Build, signature, checksums, and source checks passed on 2 January 2027.** An external VirusTotal / multi-engine antivirus scan for `v3.5.0` has **not** been uploaded or recorded yet, so we do not claim a VirusTotal score for this version.

`v3.5.0` ships the same `engine-1.3-33` Wine payload as `3.0.0`, while updating `Silvex.app` with **Console Game + Windows Game (`.exe`)** support via **Bottles**, virtual storage allotment, 16 GB / M5 Air tuning, ultrawide output options, scenery flicker fix, brighter shadows, and Engine Diagnostics. Because the Wine payload is unchanged, expect antivirus false-positive behavior similar to earlier releases (see `2.4.1` below).

### What we verified for 3.5.0

- **GitHub Actions CI ([run 53206153011](https://github.com/zidhuship/silvex/actions/runs/53206153011)):** completed successfully on `macos-26` and published [release `v3.5.0`](https://github.com/zidhuship/silvex/releases/tag/v3.5.0).
- **Automated tests:** **40 of 40** test groups passed (`./Silvex/Tests/check.sh`).
- **Engine checksums:** `Engine.tar.xz` (`e66e66449500b2a103893e2454bbd539a006538c3db8343fb9a393930c891bd5`) and `engine-1.3-33-source.tar.gz` (`beb016ebdf72eb06ab1f840f97d909f0707733fb7cfbd6bf5376f191216e7521`) matched `Silvex/Engine/release.txt`.
- **Disk image and code signature:** `hdiutil: verify` reported `VALID`, `codesign --verify --deep --strict --verbose=2` reported `satisfies its Designated Requirement`, and `codesign -dv` confirmed `Signature=adhoc`. Ad hoc signing lets macOS detect whether a file in the app was modified, but does **not** prove publisher identity, and Apple has **not** notarized the app.
- **Static source audit (tracked repository, 2 January 2027):** zero embedded private keys or API tokens found. Outbound network calls in `Silvex/Source/` happen only on explicit user action:
  - `SelfUpdate.swift`: queries `https://api.github.com/repos/zidhuship/silvex/releases/latest` (ephemeral `URLSession`) and downloads `Silvex.dmg` only when you click **Check for Updates** / **Install Update**, verifying SHA-256 before replacing the app.
  - `BottleEngineStore.swift`: downloads an engine archive only when you enter a custom `EngineManifest` URL in **Bottles** and click install, verifying SHA-256 before unpacking.

### Release artifacts (`v3.5.0`)

| File | Size (bytes) | SHA-256 |
| --- | ---: | --- |
| `Silvex.dmg` | 41,714,443 | `9cc2c4317326064342b53293b7cb49e405579f640a9d76cd1bbe714f0dad38e1` |
| `engine-1.3-33-source.tar.gz` | 6,113,407 | `beb016ebdf72eb06ab1f840f97d909f0707733fb7cfbd6bf5376f191216e7521` |
| `SHA256SUMS.txt` | 171 | `9392bcb9a5d577b32adbd3c572c9c9e90d87a4af8d27eb9a37057bf25158d91d` |
| `Engine.tar.xz` (inside `Silvex.dmg`, `engine-1.3-33`) | 38,760,624 | `e66e66449500b2a103893e2454bbd539a006538c3db8343fb9a393930c891bd5` |

### What we could not confirm for 3.5.0

- No external VirusTotal or commercial antivirus scan report has been run or linked for `v3.5.0` yet. If you upload `Silvex.dmg` yourself, check its SHA-256 matches above.
- No independent third-party security audit has been performed.
- **Bottles and Windows `.exe` files:** Silvex 3.5.0 runs any 32-bit or 64-bit Windows `.exe` you pick inside Wine. A Windows program or mod you choose can read and modify files your macOS account can reach, and Silvex cannot sandbox an untrusted executable. Only run programs and mods you trust.

## Version 3.0.0

**Not scanned separately on VirusTotal.** Its Engine had the same Wine files as 2.4.1, without the symbol tables only programmers need and with new names for our own parts. That gave nearly every one a new checksum, so the 2.4.1 results below do not cover 3.0.0 or 3.5.0. Its checksum is in `SHA256SUMS.txt` on the `v3.0.0` release page.

## Version 2.4.1

Scanned on 28 December 2026: **2 of 43 scanners show a warning** for `Silvex.dmg`. [See the current result](https://www.virustotal.com/gui/file/a0d502cdafdd5f75fec9a1380807a7e680e0f7b169a3948b9e6a770deaf9100d).

| Scanner | What it says |
| --- | --- |
| Avira | TR/W64.Agent |
| WithSecure | Trojan.TR/W64.Agent |

This version leaves out one file that set off warnings in 2.4.0 (see below). Later the same day we scanned most of the rest of the Engine in groups. Several more ordinary Wine files set off warnings:

| File | What it is | Who warns |
| --- | --- | --- |
| `difxapi.dll` | A placeholder for Windows driver installs. In the Wine source it is 98 lines, and its functions only write a "not implemented" note. | Avira, WithSecure, Avast, AVG, Cynet |
| `dsdmo.dll` | Sound effects such as echo and reverb | BitDefender and others that use the same warning name ("Yogi") |
| At least one more, in a group of 109 files from `dswave.dll` to `msftedit.dll` | Not narrowed down yet | Avira, WithSecure, Avast, AVG, Cynet |

We found the first two by splitting groups until only one file could be the cause. We did not scan those two by themselves. Both are exactly the files from our own Wine build.

We are keeping these files. Sound effects need `dsdmo.dll`, and Wine lists `difxapi.dll` among its core libraries. Taking parts out of Wine to get a lower number could break games. We believe these are false alarms, but only the antivirus companies can confirm that.

VirusTotal stopped us before the end: 261 of the Wine libraries, from `msvcrt.dll` to `xactengine3_6.dll`, have no result yet. In some of the scanned groups, several scanners ran out of time.

A few single tools also get a warning from one scanner each: Microsoft for `find.exe` and `lodctr.exe`, and McAfee for `icacls.exe`. Those come from Wine too.

Twenty other scanners ran out of time and gave no answer, Avast and AVG among them. So we do not know yet if those two still warn.

## Version 2.4.0

Scanned on 28 December 2026: **4 of 60 scanners show a warning** for `Silvex.dmg`. [See the current result](https://www.virustotal.com/gui/file/1df1b74e40d87866e8853efb9445c3f322043fe5270ca693ef959b71d0289f66).

| Scanner | What it says |
| --- | --- |
| Avast | Win64:MalwareX-gen [Misc] |
| AVG | Win64:MalwareX-gen [Misc] |
| Avira | TR/W64.Agent |
| WithSecure | Trojan.TR/W64.Agent |

These are broad names, not a specific known virus. "Win64" and "W64" point to Windows code, and the Engine is full of it. The file checks further down were done for version 2.0, not repeated for 2.4.0.

**One file that sets them off.** On 28 December 2026 we scanned the Engine in smaller and smaller groups, down to single files. `fsutil.exe` alone [gets 4 of 70](https://www.virustotal.com/gui/file/c524bdecf33c679309f9811b976a646223ce17769d81db2f6f8e989111957be9), with the same names from Avast, Avira and WithSecure as the disk image.

It is a small tool that comes with Wine. Its source is 137 lines, and all it does is make a hard link, which is a second name for a file. We found no network code, no password access and nothing hidden in it, so we believe this is a false alarm. Only the antivirus companies can confirm that.

Nothing in Silvex uses this tool, so version 2.4.1 leaves it out. It was not the only cause: Avira and WithSecure still warn about 2.4.1 (see above). We did not change any file to make it look different to scanners.

Our own game loader got 0 of 66, and our Metal bridge got 0 of 64. We did not scan every other file in the Engine by itself. In groups of files, a few other scanners showed a warning that they do not show for the disk image.

A low number is not proof that a file is safe, and a warning is not proof that it is harmful.

## Version 2.0

Checked on 25 December 2026. Version 2.0.1 has the same Engine, so expect similar warnings.

### What VirusTotal showed

| File | Result |
| --- | --- |
| `Silvex.dmg` (2.0) | 7 of 59 scanners show a warning |
| `Engine.tar.xz`, the packed Engine inside it | 12 of 59 scanners show a warning |
| The Silvex app itself | 0 of 64 |

The results can change as scanners update. [See the current result for the 2.0 disk image](https://www.virustotal.com/gui/file/86471e82969f0267d58098b07873169937e3dc80fb2d150d5ceb5888c47e1aab).

### Why it probably happens

- **It carries Windows files.** Silvex runs a Windows game on a Mac, so the Engine holds more than 750 Windows files, nearly all of them from Wine. That is unusual inside a Mac app.
- **The game loader works like a loader.** It puts the game's code into memory and starts programs. Some malware does this too, so scanners are wary of it.
- **Silvex is not signed with a paid Apple developer account.** Scanners have no known publisher to trust, and macOS shows its own warning. [Why it is not signed](VISION.md#why-is-the-dmg-not-signed).

Most of the warnings use broad names, such as "MalwareX-gen", not the name of a specific known virus. One scanner says "Reverseshell", so we looked for that directly.

### What we checked in 2.0

- The disk image on GitHub is exactly the one we built.
- All 755 Windows files from Wine match our own Wine build, apart from build dates and a hidden user name.
- The Wine source we built from matches its expected checksum.
- We found nothing in the game loader's source that lets anyone connect to your Mac or that sends your data out. It blocks the game from reaching the internet. That block does not cover mods you add.
- The four web domains VirusTotal listed for the disk image had no warnings.

### What we could not confirm

- We did not look for the single files behind the 2.0 warnings.
- We read the game loader's source, but we have not rebuilt it to compare with the one in the disk image.
- This was our own check, not an independent security audit.

## Check it yourself

Download Silvex only from the [releases page](https://github.com/zidhuship/silvex/releases). Then run this in Terminal:

```bash
shasum -a 256 ~/Downloads/Silvex.dmg
codesign --verify --deep --strict /Applications/Silvex.app
```

For Silvex 3.5.0 it should show:

```
9cc2c4317326064342b53293b7cb49e405579f640a9d76cd1bbe714f0dad38e1
```

For Silvex 2.4.1 it should show:

```
a0d502cdafdd5f75fec9a1380807a7e680e0f7b169a3948b9e6a770deaf9100d
```

For Silvex 2.4.0 it should show:

```
1df1b74e40d87866e8853efb9445c3f322043fe5270ca693ef959b71d0289f66
```

For Silvex 2.0 it should show:

```
86471e82969f0267d58098b07873169937e3dc80fb2d150d5ceb5888c47e1aab
```

For Silvex 2.0.1 it should show:

```
8523af60bbf39f6bb8b9d6db04602c22776403b81c3590c9d05a8041b7c4b78b
```

If it shows anything else, do not open the file. Other versions have their own checksum in `SHA256SUMS.txt` on the releases page.

The source code for the app is in this repository, and the Engine source is attached to each release that has a new Engine. If you are not comfortable with the warnings, wait and do not install it.
