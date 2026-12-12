#!/usr/bin/env bash
# build-kex.sh <sha> <directory>
#
# Builds kex at commit <sha> into <directory>, keeping only what running it
# needs: the source tree (kex reads src/stdlib at run time), build/kex and
# build/runtime/beam. The workflow caches <directory> by commit, so a commit
# is built once: today's kex@head is tomorrow's kex@prev.
set -euo pipefail

sha="$1"
directory="$2"

if [ -x "${directory}/build/kex" ]; then
  echo "kex ${sha} already built in ${directory}"
  exit 0
fi

rm -rf "${directory}"
git init -q "${directory}"
git -C "${directory}" fetch -q --depth 1 https://github.com/kexhq/kex "${sha}"
git -C "${directory}" checkout -q FETCH_HEAD

cmake -S "${directory}" -B "${directory}/build" -G "Unix Makefiles" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "${directory}/build" --parallel "$(getconf _NPROCESSORS_ONLN)" \
  --target kex kex_runtime_beams kex_prelude_beam

find "${directory}/build" -mindepth 1 -maxdepth 1 ! -name kex ! -name runtime -exec rm -rf {} +
find "${directory}/build/runtime" -mindepth 1 -maxdepth 1 ! -name beam -exec rm -rf {} +
rm -rf "${directory}/.git"
"${directory}/build/kex" --version
