#!/usr/bin/env bash
# Builds one Rust entry that uses crates. Cargo only builds inside a package,
# so this makes one around the entry, with the crates pinned in tools/rust,
# builds it for release, and puts the program in the directory. The crates are
# compiled once, in a folder the entries share.
#
#   tools/build-rust.sh <entry.rs> <directory>
set -euo pipefail

entry=$1
directory=$2
project="${directory}/project"
target="$(cd "$(dirname "${directory}")" && pwd)/cargo"

rm -rf "${project}"
mkdir -p "${project}/src"
cp "$(dirname "$0")"/rust/Cargo.{toml,lock} "${project}/"
cp "${entry}" "${project}/src/main.rs"
CARGO_TARGET_DIR="${target}" cargo build --quiet --release --locked --manifest-path "${project}/Cargo.toml"
cp "${target}/release/bench" "${directory}/$(basename "${entry}" .rs)"
