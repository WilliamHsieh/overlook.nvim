#!/bin/sh
set -eu

root=$(pwd)
stage=$(mktemp -d "$root/.vimdoc.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT HUP INT TERM
cp -R lua scripts "$stage/"
mkdir -p "$stage/.deps"
ln -s "$root/.deps/mini.nvim" "$stage/.deps/mini.nvim"
(
  cd "$stage"
  nvim --headless --noplugin -u NONE -l scripts/generate_vimdoc.lua
)
if [ -d doc ]; then mv doc "$stage/old-doc"; fi
if ! mv "$stage/doc" doc; then
  if [ -d "$stage/old-doc" ]; then mv "$stage/old-doc" doc; fi
  exit 1
fi
