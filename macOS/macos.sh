#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app="../Ужмёмся.app"
dir="$app/Contents"
mkdir -p "$dir"/{Resources,MacOS}
cp Info.plist "$dir/"
cp Flat.icns "$dir/Resources/"
swiftc -O -module-cache-path "${TMPDIR:-/tmp}/FlatModules" Flat.swift -o "$dir/MacOS/Flat"
cp -R ../Flat "$dir/Resources/"
codesign --sign - --force "$app"
