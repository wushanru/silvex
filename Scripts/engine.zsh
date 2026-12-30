#!/bin/zsh -f
# SPDX-License-Identifier: GPL-3.0-or-later
# Install the ready-built engine that comes inside Silvex. This script never accepts or runs a game.
set -euo pipefail
umask 077
here=${0:A:h}
source "$here/stack.zsh"
parent="$HOME/Library/Application Support/Silvex/Engines"
root="$parent/$own_folder-1.3"
named="$parent/$old_folder-1.3" # the same engine before it had Silvex's name
older="$parent/$old_folder-1.2" # the engine before this one, only read
wine="$root/target/wine-cx"
prefix="$root/target/wineprefix-play"
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
zmodload zsh/system
zmodload zsh/zselect
step() { print -r -- "SX_STEP $*" }
percent() { print -r -- "SX_PERCENT $1" }
fail() { print -ru2 -- "$*"; exit 1 }
need() { print -ru2 -- "SX_ACTION $1"; fail "$2" }
[[ $# == 0 ]] || fail 'Unexpected setup argument.'
step "Checking this Mac"
percent 0
typeset -A facts
while IFS='=' read -r key value; do facts[$key]=$value; done < "$here/Engine.txt"
[[ "$facts[files]" == <1-> && "$facts[macos]" == <1->.<0-> && "$facts[sha256]" =~ '^[0-9a-f]{64}$' ]] ||
  fail 'Reinstall Silvex. Its engine details are missing.'
autoload -Uz is-at-least
[[ $(uname -m) == arm64 ]] || fail 'Use a Mac with Apple Silicon.'
is-at-least "$facts[macos]" "$(sw_vers -productVersion)" || fail "The ready-built engine needs macOS $facts[macos] or later."
arch -x86_64 /usr/bin/true 2>/dev/null || need rosetta 'Install Rosetta from Apple, then try again.'
for dir in "${parent:h}" "$parent" "$named" "$root" "$root/target" "$wine" "$prefix"; do
  [[ ! -L "$dir" ]] || fail 'A setup folder is a symbolic link. Move the Engines folder aside, then try again.'
done
mkdir -p "$parent"
lock="$parent/.setup-13.lock"
[[ ! -L "$lock" ]] || fail 'Invalid lock file.'
: >> "$lock"
zsystem flock -t 0 -f fd "$lock" || fail 'Another Silvex setup is already running.'
# An engine with the earlier name moves to the new one as it is: Apple's files, saves and Windows folder stay in it.
if [[ ! -e "$root" && -f "$named/.silvex-prebuilt" ]]; then
  mv "$named" "$root" || fail 'Could not rename the engine folder. Nothing was changed.'
  # Saves that were brought in from it once are not brought in again.
  list="${parent:h}/imported-prefixes"
  if [[ -f "$list" && ! -L "$list" ]]; then
    lines=(${(f)"$(<"$list")"})
    for line in $lines; do
      [[ "$line" == "$named/"* ]] || continue
      line=${line#"$named"}
      print -r -- "$root${line/Local\/$old_name\//Local/$own_name/}" >> "$list"
    done
  fi
fi
for dir in "$root/target" "$wine" "$prefix"; do
  [[ ! -L "$dir" ]] || fail 'A setup folder is a symbolic link. Move the Engines folder aside, then try again.'
done
[[ ! -e "$root" || -f "$root/.silvex-prebuilt" ]] ||
  fail "Silvex's Engines folder holds an engine that was built on this Mac. Move it aside before you install the ready-built one."
framework="$wine/lib/external/D3DMetal.framework"
names=(d3d10 d3d11 d3d12 d3d12core dxgi nvapi64 nvngx-on-metalfx)
from=''
if [[ ! -f "${GPTK_DMG:-}" ]]; then
  if [[ -d "$older/target/wine-cx/lib/external/D3DMetal.framework" && ! -L "$older" ]]; then
    from="$older/target/wine-cx/lib"
  fi
fi
inherit=0
[[ -z "$from" ]] || inherit=1
if [[ ! -e "$wine/.apple-added" ]] && (( ! inherit )); then
  [[ -f "${GPTK_DMG:-}" && "${GPTK_DMG:e:l}" == dmg ]] ||
    need toolkit 'Choose the Game Porting Toolkit disk image from Apple, then try again.'
fi
free_kb=$(df -Pk "$parent" | awk 'NR == 2 {print $4}')
(( free_kb >= 2 * 1024 * 1024 )) || fail 'Free at least 2 GB on your startup disk, then try again.'

step "Checking the engine"
[[ $(shasum -a 256 < "$here/Engine.tar.xz") == "$facts[sha256]  -" ]] || fail 'The engine inside Silvex is damaged. Download Silvex again.'
percent 5

step "Unpacking the engine"
mkdir -p "$root"
/bin/rm -f "$root/.silvex-ready"
# The optional FSR 4 bridge is built from one engine's source and belongs to that one only.
/bin/rm -rf "$root/target/metal-fsr4"
# The version goes in at the end: an update that was interrupted is offered again.
print -r -- unfinished > "$root/.silvex-prebuilt"
# macOS already asked about Silvex, and this archive is sealed inside it and was checked above.
# Through a pipe, tar does not put the app's download flag on each file, which would stop Wine.
count=0 last=5
/bin/cat "$here/Engine.tar.xz" | /usr/bin/tar -xvJf - -C "$root" 2>&1 | while IFS= read -r line; do
  case "$line" in
    x\ *) ;;
    *) print -ru2 -- "$line"; continue ;;
  esac
  (( count += 1 ))
  now=$(( 5 + 55 * count / facts[files] ))
  if (( now > last && now <= 60 )); then last=$now; percent $now; fi
done
# Earlier engines had this Wine tool. Nothing uses it and antivirus programs warn about it (SECURITY.md).
/bin/rm -f "$wine/lib/wine/x86_64-windows/fsutil.exe" "$prefix/drive_c/windows/system32/fsutil.exe"
# What an earlier engine left under its earlier name: its own programs and source, which the archive replaced above.
/bin/rm -f "$root/.$old_name-root" "$root/tools/macos/$old_name.sh" "$root/$old_name.toml" "$root/$old_name.example.toml" "$root/README-$old_folder-0.1.19.md" \
  "$root/target/release/$old_name" "$root/target/x86_64-pc-windows-gnullvm/release/$old_name.exe" "$wine/.$old_name-patches" \
  "$root/target/metal/$old_name-family.h" "$root/target/metal/x86_64-unix/${old_name}_metal.so" \
  "$root/target/metal/x86_64-unix/$old_name-msc-worker" "$root/target/metal/x86_64-windows/${old_name}_metal.dll" \
  "$root/target/metal/arm64-unix/${old_name}_metal.dylib"
/bin/rm -rf "$root"/crates/$old_name-*(N/) "$root"/apps/$old_name(N/)
# Printed text of earlier starts that nothing reads, and the window's app from before it was called Silvex Launcher.
/bin/rm -f "$root"/target/(prebuild|prewarm).????????(N.)
/bin/rm -rf "$root/target/Silvex Game.app"
# The prepared shaders and pictures the engine keeps in its Windows folder go on under the new name.
for kept in "$prefix"/drive_c/users/*/AppData/Local/$old_name(N/); do
  [[ -e "${kept:h}/$own_name" ]] || mv "$kept" "${kept:h}/$own_name"
done
for kept in "$prefix"/drive_c/users/*/AppData/Local/$own_name/cache/images/$old_name-image-*(N.); do
  mv -n "$kept" "${kept:h}/$own_name-image-${${kept:t}#$old_name-image-}"
done
percent 60

if [[ ! -e "$wine/.apple-added" ]] && (( inherit )); then
  step "Adding Apple graphics"
  # The same files the toolkit's disk image holds, from the engine they were already added to.
  mkdir -p "$wine/lib/external"
  /bin/cp -cRp "$from/external/" "$wine/lib/external/" 2>/dev/null || ditto "$from/external" "$wine/lib/external" ||
    fail 'Copying Apple graphics from the earlier engine failed. Check your free space, then try again.'
  for name in $names; do
    for file in wine/x86_64-unix/$name.so wine/x86_64-windows/$name.dll; do
      [[ ! -e "$from/$file" ]] || /bin/cp -RpP "$from/$file" "$wine/lib/$file" ||
        fail 'Copying Apple graphics from the earlier engine failed. Check your free space, then try again.'
    done
  done
  : > "$wine/.apple-added"
elif [[ ! -e "$wine/.apple-added" ]]; then
  step "Adding Apple graphics"
  outer=$(mktemp -d); inner=$(mktemp -d)
  unmount() {
    hdiutil detach -quiet "$inner" 2>/dev/null || true
    hdiutil detach -quiet "$outer" 2>/dev/null || true
    rmdir "$inner" "$outer" 2>/dev/null || true
  }
  trap unmount EXIT
  trap 'exit 1' INT TERM HUP
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$outer" "$GPTK_DMG" ||
    need toolkit "macOS could not open ${GPTK_DMG:t}. Download it again from Apple."
  percent 65
  evaluation=("$outer"/Evaluation*.dmg(N))
  (( $#evaluation )) || need toolkit "${GPTK_DMG:t} is not the Game Porting Toolkit. Choose the .dmg named Game_Porting_Toolkit."
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$inner" "$evaluation[1]" ||
    need toolkit "macOS could not open ${evaluation[1]:t}. Download the toolkit again from Apple."
  [[ -d "$inner/redist/lib/external/D3DMetal.framework" ]] ||
    need toolkit "${GPTK_DMG:t} has no D3DMetal. Download the newest Game Porting Toolkit."
  percent 70
  ditto "$inner/redist/lib/" "$wine/lib/" || fail 'Copying from the Game Porting Toolkit failed. Check your free space, then try again.'
  : > "$wine/.apple-added"
  unmount
  trap - EXIT INT TERM HUP
fi
[[ -d "$framework" ]] || fail 'The Apple graphics files are missing. Choose the toolkit again in Setup.'
percent 75

# Wine makes its Windows folder the first time it runs. Saves live there, so an existing one is kept.
step "Starting Wine for the first time"
log=$(mktemp)
fresh=1
[[ ! -d "$prefix" ]] || fresh=0
# Asking for the version would also gather the saves of every Wine folder on this Mac, in a folder beside Silvex's. Play
# brings in what belongs to the player.
starter="$root/tools/macos/silvex.sh"
names_of "$root"
export SVX_SUPPORT_DIR="${parent:h}" SVX_SAVES_FOLDER=0
hand_over
"$starter" --version > "$log" 2>&1 &
job=$!
trap 'kill -TERM $job 2>/dev/null; /bin/rm -f -- "$log"' EXIT
trap 'exit 1' INT TERM HUP
expected=1020 # files in a new Windows folder
while kill -0 $job 2>/dev/null; do
  if (( fresh )) && [[ -d "$prefix" ]]; then
    count=$(find "$prefix" 2>/dev/null | wc -l || true)
    now=$(( 75 + 22 * count / expected ))
    percent $(( now < 97 ? now : 97 ))
  fi
  zselect -t 50 || true
done
wait $job || { cat "$log" >&2; fail 'Wine did not start. Try again, or see the setup guide.' }
/bin/rm -f -- "$log"
trap - EXIT INT TERM HUP
percent 97

step "Checking the finished engine"
touch "$root/.silvex-managed" "$root/.silvex-studio" "$root/.silvex-metal-ir" "$root/.silvex-timing" "$root/.silvex-audio" "$root/.silvex-smooth"
SVX_ROOT="$root" /bin/zsh -f "$here/Play Silvex.command" --check-runtime
print -r -- "$facts[version]" > "$root/.silvex-prebuilt"
touch "$root/.silvex-ready"
percent 100
