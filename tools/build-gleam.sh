#!/usr/bin/env bash
# Builds one Gleam entry. Gleam only compiles inside a project, so this makes
# one around the entry, with the packages pinned in tools/gleam, exports it as
# users do for production (`gleam export erlang-shipment`), and puts every
# compiled module in one directory, where `erl -pa` finds them.
#
#   tools/build-gleam.sh <entry.gleam> <directory>
set -euo pipefail

entry=$1
directory=$2
project="${directory}/project"

rm -rf "${project}"
mkdir -p "${project}/src"
cp "$(dirname "$0")"/gleam/{gleam,manifest}.toml "${project}/"
cp "${entry}" "${project}/src/"
(cd "${project}" && gleam export erlang-shipment)
cp "${project}"/build/erlang-shipment/*/ebin/*.beam "${directory}/"
