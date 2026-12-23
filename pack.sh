#!/bin/bash
# pack.sh PACK.tar.xz: makes the reference pack of a finished bootstrap. It runs in the official rattle/ folder.
# It also has the new compiler write the MIR of each program in tests/first_programs.

set -euo pipefail
shopt -s inherit_errexit
# The licenses of all that is linked into the compiler have to go wherever it goes. This needs the caller's Rust settings.
# crates.io has withdrawn serde 1.0.229, and cargo takes a withdrawn version only if a lock file names it. The official
# script asks for each crate without one, so a copy of it gives cargo antt's lock file there too.
sed '/^  echo .* | depend_on$/a\  install -m 644 Cargo.lock "$work/fetch"' bootstrap/notices.sh > bootstrap/notices-locked.sh
[ "$(grep -c 'install -m 644 Cargo.lock' bootstrap/notices-locked.sh)" = 2 ]
bash bootstrap/notices-locked.sh
# The names of the crates and the arguments of a step come from the official build's own functions.
source bootstrap/steps.sh

pack=build/pack
rm -rf $pack
mkdir -p $pack/{stage2,stage5,first_programs}
install build/rattle $image $pack
cp -r build/compiler $pack/generated
cp -r build/call-table build/notices $pack

crates=$(crates compiler/cli/rattle)
for crate in $crates; do
  it=$(name "$crate")
  cp "build/stage2/$it".{interface,codegen-interface,object} $pack/stage2
  cp "build/stage5/$it".{interface,codegen-interface,bodies,object} $pack/stage5
done
cp build/stage2/{antt.shims,rattle.imports} $pack/stage2
cp build/stage5/rattle $pack/stage5

# MIR holds the path of its source, so each program is named by its path from here.
interfaces=()
for it in core std; do
  interfaces+=(--interface "build/stage5/$it.interface" --codegen-interface "build/stage5/$it.codegen-interface")
done
for program in tests/first_programs/*/; do
  program=${program%/}
  step build/rattle $pack/first_programs "$program" bodies "${interfaces[@]}" "$program/src/main.rt"
done

(cd $pack && find . -type f -printf '%P\n' | sort | xargs -d '\n' sha256sum) > build/SHA256SUMS
mv build/SHA256SUMS $pack
for folder in stage2 stage5 first_programs; do echo "$folder: $(find $pack/$folder -type f | wc -l) files"; done
sha256sum $pack/rattle

XZ_OPT=-T0 tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -cJf "$1" -C $pack .
ls -l "$1"
sha256sum "$1"
