#!/usr/bin/env bash
# Checks that the version is the same everywhere, and writes the changelog, from
# that version back to the first one, to RELEASE_NOTES.md. Usage: release-notes.sh [tag]
set -euo pipefail

toc=$(sed -n 's/^## Version:[[:space:]]*//p' AyaUI.toc | tr -d '\r')
lua=$(sed -n 's/^ns\.VERSION = "\(.*\)".*/\1/p' AyaUI.lua)
log=$(sed -n 's/^## \([0-9][^ ]*\).*/\1/p' CHANGELOG.md | head -n 1)
tag=${1:-$toc}

fail() { echo "::error::$1"; exit 1; }

[[ $tag =~ ^[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)[0-9]*)?$ ]] || fail "The tag $tag should look like 1.2.0 or 1.2.0-beta1."
version=${tag%%-*}
[[ $toc == "$version" ]] || fail "AyaUI.toc says $toc, but this is $version."
[[ $lua == "$version" ]] || fail "AyaUI.lua says $lua, but this is $version."
[[ $log == "$version" ]] || fail "The newest version in CHANGELOG.md is $log, but this is $version."

notes=$(awk -v v="$version" '/^## /{ on = ($2 == v); next } on' CHANGELOG.md)
[[ $notes == *[![:space:]]* ]] || fail "CHANGELOG.md has no notes for $version."
awk -v v="$version" '/^## / && $2 == v { on = 1 } on' CHANGELOG.md > RELEASE_NOTES.md
echo "Version $version is the same everywhere."
