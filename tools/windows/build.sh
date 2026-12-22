#!/usr/bin/env bash
# Cross-builds the Windows executable on Linux: Blood emits LLVM IR for Windows, clang compiles
# the shards in parallel, and lld links them against import libraries made from plain .def files.
# Needs `blood`, `clang` and `lld-link` on PATH. Usage: build.sh [ENTRY] [OUT.exe] [console|windows]
set -euo pipefail
entry=${1:-hemo.main}; out=${2:-build/hemo.exe}; subsystem=${3:-console}
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd)
obj_cache=${HEMO_OBJ_CACHE:-$HOME/.cache/hemo/obj}; work="$root/build/win"; libs="$root/build/winlibs"
mkdir -p "$work" "$libs" "$(dirname "$root/$out")"
for def in "$here"/*.def; do
  lib="$libs/$(basename "${def%.def}").lib"
  [ "$lib" -nt "$def" ] || lld-link /lib "/def:$def" /machine:x64 "/out:$lib" >/dev/null
done
flags="--target=x86_64-pc-windows-msvc -march=x86-64-v3"
[ "$libs/crt0.obj" -nt "$here/crt0.c" ] || clang $flags -O2 -ffreestanding -fms-extensions -c "$here/crt0.c" -o "$libs/crt0.obj"
cd "$root"
rm -rf "$work/ir"
blood build "$entry" --target x86_64-pc-windows-msvc --emit ir -o "$work/ir"
cd "$work/ir"
mkdir -p "$obj_cache"
# An object is named by its shard's hash, so an unchanged shard is never compiled twice.
sha256sum ./*.ll | awk '{print $1, $2}' > "$work/shards"
awk '{print $1, $2}' "$work/shards" | xargs -P "$(nproc)" -n 2 sh -c '
  obj="'"$obj_cache"'/$0.obj"
  [ -f "$obj" ] || clang -c "$1" -o "$obj.$$" --target=x86_64-pc-windows-msvc -O3 -march=x86-64-v3 -ffp-contract=off \
    -Wno-override-module -ffunction-sections -fdata-sections -faddrsig -fms-runtime-lib=dll && { [ -f "$obj" ] || mv "$obj.$$" "$obj"; }'
awk -v c="$obj_cache" '{print c "/" $1 ".obj"}' "$work/shards" > "$work/link.rsp"
lld-link "/out:$root/$out" /entry:mainCRTStartup "/subsystem:$subsystem" /NODEFAULTLIB /STACK:8388608 \
  /OPT:REF /OPT:SAFEICF /DEBUG:NONE /Brepro "@$work/link.rsp" "$libs"/crt0.obj "$libs"/*.lib
ls -la "$root/$out"
