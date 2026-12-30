# SPDX-License-Identifier: GPL-3.0-or-later
# Read by the launcher, engine.zsh and install.zsh.

# The engine's settings start with SVX_, its programs and folder have Silvex's own name. Engines from before 1.3-33 had
# another, spelled only here and in Core.swift: they are recognised, played as they are, and renamed by an update.
own_name=silvex
own_folder=Silvex
old_name=winmac
old_folder=WinMac
# names_of <engine>: sets file_name to the name its programs have.
file_name=$own_name
names_of() {
  file_name=$own_name
  [[ ! -e "$1/target/metal/x86_64-unix/${own_name}_metal.so" ]] || return 0
  if [[ -e "$1/target/metal/x86_64-unix/${old_name}_metal.so" || -e "$1/target/metal/x86_64-windows/${old_name}_metal.dll" ||
        -e "$1/.$old_name-root" || -d "$1/crates/$old_name-gpu" ]]; then file_name=$old_name; fi
}
# Settings somebody made under the earlier names count as well.
take_names() {
  local name
  for name in ${(k)parameters[(I)${(U)old_name}_*]}; do
    typeset -gx "SVX_${name#*_}=${(P)name}"
    unset "$name"
  done
}
# An engine with the earlier name gets every setting that is exported now, and none that is not. Others read SVX_ themselves.
hand_over() {
  local name
  [[ "$file_name" == "$old_name" ]] || return 0
  for name in ${(k)parameters[(I)${(U)old_name}_*]}; do unset "$name"; done
  for name in ${(k)parameters[(I)SVX_*]}; do
    if [[ "${(Pt)name}" == *export* ]]; then typeset -gx "${(U)old_name}_${name#SVX_}=${(P)name}"; fi
  done
}

# What the patched source of the first engine must look like.
# Needs $here (this folder). Every file a patch touches is compared, by content, and nothing is changed.
stack_base=c5e5aa9f6ff596ead3bf9637c83151fe4a88ffa1
stack_order=(wasd shader-progress studio metal-cache performance audio smooth)
stack_files=(
  crates/$old_name-game/src/hooks.rs crates/$old_name-gpu/src/lib.rs crates/$old_name-gpu/src/metal/bridge.rs
  crates/$old_name-gpu/src/overlay.rs crates/$old_name-hle/src/modules/apu.rs crates/$old_name-hle/src/modules/dsp/convolve.rs
  crates/$old_name-hle/src/modules/gameinput.rs crates/$old_name-hle/src/modules/lifecycle.rs tools/macos/metal-bridge.sh
  tools/macos/patches/coreaudio-output-cushion.patch tools/macos/patches/ntdll-timed-wait-yield.patch
)
# The source Silvex 1.0 to 1.2 left behind after each patch, oldest first. Setup updates these in place.
stack_earlier=(
  b3b9f3f95bfc366fa6cef293cad197084483aca2 630dc0e0078166666730403112aebb73e3fbbdb2
  532ac9c9f757823971bfa4a52a7264888aacd8b1 5e1039aa54c5ef7f15a68f171c1920dd11f5bacb
  5eec69f49b77bfc16cb478249e30607b3421611e 0abff656de80f3b131a02ddde1b851d78e1fbb78
)

# stack_scan <engine> <private folder>: sets stack_state to current, earlier, legacy, partial, stock or changed.
# For partial, stack_missing names the patches left to apply. New Git objects stay in the private folder.
stack_scan() {
  local root=$1 scratch=$2 now tree name objects
  stack_state=changed stack_missing=() stack_tree=''
  objects=$(git -C "$root" rev-parse --path-format=absolute --git-path objects) || return 1
  mkdir -p "$scratch/objects" || return 1
  local -x GIT_INDEX_FILE="$scratch/index" GIT_OBJECT_DIRECTORY="$scratch/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$objects"
  git -C "$root" read-tree "$stack_base" || return 1
  local present=()
  for name in $stack_files; do
    [[ ! -L "$root/$name" ]] || return 0
    [[ ! -f "$root/$name" ]] || present+=("$name")
  done
  git -C "$root" rm -q --cached --ignore-unmatch -- $stack_files >/dev/null || return 1
  git -C "$root" -c core.autocrlf=false -c core.fileMode=true add -f -- $present || return 1
  now=$(git -C "$root" write-tree) || return 1
  git -C "$root" read-tree "$stack_base" || return 1
  if [[ "$now" == "$(git -C "$root" write-tree)" ]]; then stack_state=stock; return 0; fi
  # wasd-v1.1 is the first release's keyboard patch, on its own or with the shader count.
  git -C "$root" apply --cached --whitespace=nowarn "$here/Patches/wasd-v1.1.patch" || return 1
  if [[ "$now" == "$(git -C "$root" write-tree)" ]]; then stack_state=legacy; return 0; fi
  git -C "$root" read-tree "$stack_base" || return 1
  local -i at=0 found=0
  for name in $stack_order; do
    at+=1
    git -C "$root" apply --cached --whitespace=nowarn "$here/Patches/$name.patch" || return 1
    tree=$(git -C "$root" write-tree) || return 1
    if [[ "$now" == "$tree" ]]; then found=$at; fi
  done
  stack_tree=$tree
  if (( found == $#stack_order )); then stack_state=current
  elif (( found )); then stack_state=partial; stack_missing=(${stack_order[found+1,-1]})
  elif (( ${stack_earlier[(Ie)$now]} )); then stack_state=earlier; stack_was=${stack_earlier[(Ie)$now]}
  fi
  return 0
}
