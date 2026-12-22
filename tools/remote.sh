#!/usr/bin/env bash
# Usage: tools/remote.sh 'CMD'. For working on Windows with a Linux build machine: runs CMD there in a
# synced copy, then fetches build/hemo.exe. Settings come from the environment or an ignored `.remote` file:
#   HEMO_HOST  the ssh host
#   HEMO_DIR   the folder to sync into, under the home folder there (default hemo-build)
#   HEMO_ENV   a script to source there first, if blood, clang and lld-link aren't on its PATH
set -euo pipefail
cd "$(dirname "$0")/.."
[ ! -f .remote ] || . ./.remote
host=${HEMO_HOST:?set HEMO_HOST to an ssh host}; dir=${HEMO_DIR:-hemo-build}; env=${HEMO_ENV:-/dev/null}
tar -cf - --exclude=./.git --exclude=./build --exclude=./.blood --exclude=./.remote . | ssh -o ConnectTimeout=10 "$host" "
  set -e; mkdir -p ~/$dir ~/$dir.in; rm -rf ~/$dir.in/*; tar -xf - -C ~/$dir.in
  rsync -rlc --delete --exclude=/build --exclude=/.blood --exclude=/package.lock ~/$dir.in/ ~/$dir/
  . $env; cd ~/$dir; $1"
mkdir -p build
case "$1" in *build.sh*|*check.sh*) scp -q "$host:$dir/build/hemo.exe" build/hemo.new.exe && mv -f build/hemo.new.exe build/hemo.exe ;; esac
