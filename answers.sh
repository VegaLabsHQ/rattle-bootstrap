#!/bin/bash
# answers.sh PACK FIRST LAST ANSWERS: writes what the programs of the official generator do for the seeds from FIRST to LAST,
# when the official compiler compiles them. It runs in the official rattle/ folder. PACK is the folder of the reference pack.

set -euo pipefail
shopt -s inherit_errexit
here=$(dirname "$(realpath "$0")")
pack=$1
# The names of the crates and the arguments of a step come from the official build's own functions.
source bootstrap/steps.sh

# Only these two crates aren't a part of the compiler, so the pack doesn't have them.
own=(compiler/backend/codegen/baseline/tests/{programs:test_programs,fuzz:x64_fuzz})
folder=build/fuzz
mkdir -p $folder
for crate in $(crates "${own[1]}"); do
  [[ " ${own[*]} " != *" $crate "* ]] || continue
  cp "$pack/stage5/$(name "$crate")".{interface,codegen-interface,object} $folder
done
for crate in "${own[@]}"; do
  for kind in interface codegen-interface object; do source_step "$pack/rattle" $folder "$crate" $kind; done
done
link "$pack/rattle" $folder x64_fuzz
sha256sum $folder/x64_fuzz

# Many programs abort. None of them is to leave a file with its memory.
ulimit -c 0
time python3 "$here/answers.py" $folder/x64_fuzz "${@:2}"
sha256sum "$4"
