#!/bin/sh
# Check that every release version reference agrees.
#
# Cargo.toml is the source of truth. The Cargo.lock entry, the Lua module,
# every versioned source rockspec (name, version, and tag), README, API docs,
# and release notes must all carry the same version. Historical rockspecs stay
# in the repository; the one matching Cargo.toml is the current release.
# `scripts/rockspec.sh` runs this before invoking LuaRocks so a version
# mismatch fails fast instead of producing a tree that looks valid.
#
# Set EXPECTED_VERSION=x.y.z to also assert the release being prepared.
set -eu
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

fail() {
  echo "version check: $*" >&2
  exit 1
}

version=$(sed -n 's/^version = "\([0-9][0-9.]*\)"$/\1/p' "$ROOT/Cargo.toml" |
  head -n 1)
[ -n "$version" ] || fail "could not read the package version from Cargo.toml"
case $version in
  *[!0-9.]*) fail "Cargo.toml version '$version' is not numeric" ;;
esac
if [ -n "${EXPECTED_VERSION:-}" ] && [ "$version" != "$EXPECTED_VERSION" ]; then
  fail "Cargo.toml has $version, expected $EXPECTED_VERSION"
fi

check() {
  label=$1
  actual=$2
  expected=$3
  if [ "$actual" != "$expected" ]; then
    fail "$label is '$actual', expected '$expected'"
  fi
}

lock_version=$(grep -A2 '^name = "lua-polars"$' "$ROOT/Cargo.lock" |
  sed -n 's/^version = "\(.*\)"$/\1/p' | head -n 1)
check "Cargo.lock version" "$lock_version" "$version"

lua_version=$(sed -n 's/^  _VERSION = "\([^"]*\)",$/\1/p' "$ROOT/polars.lua" |
  head -n 1)
check "polars.lua _VERSION" "$lua_version" "$version"

ROCKSPEC=
rock_count=0
for candidate in "$ROOT"/lua-polars-*.rockspec; do
  [ -f "$candidate" ] || continue
  rock_count=$((rock_count + 1))
  rock_name=$(basename "$candidate" .rockspec)
  case $rock_name in
    lua-polars-[0-9]*-1) ;;
    *) fail "rockspec filename '$rock_name' is not lua-polars-X.Y.Z-1" ;;
  esac
  rock_number=${rock_name#lua-polars-}
  rock_number=${rock_number%-1}

  rock_version=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$candidate" | head -n 1)
  check "rockspec $rock_name version" "$rock_version" "$rock_number-1"

  rock_tag=$(sed -n 's/^[[:space:]]*tag = "\(.*\)",$/\1/p' "$candidate" | head -n 1)
  check "rockspec $rock_name source tag" "$rock_tag" "v$rock_number"

  if [ "$rock_number" = "$version" ]; then
    [ -z "$ROCKSPEC" ] || fail "more than one rockspec for version $version"
    ROCKSPEC=$candidate
  fi
done
[ "$rock_count" -gt 0 ] || fail "no lua-polars-*.rockspec found"
[ -n "$ROCKSPEC" ] || fail "no rockspec for version $version"

rock_name=$(basename "$ROCKSPEC" .rockspec)
rock_tag=$(sed -n 's/^[[:space:]]*tag = "\(.*\)",$/\1/p' "$ROCKSPEC" | head -n 1)

readme_version=$(sed -n 's/^`\([0-9][0-9.]*\)` is an eager-first MVP:$/\1/p' \
  "$ROOT/README.md" | head -n 1)
check "README status version" "$readme_version" "$version"

api_version=$(sed -n '1s/^# lua-polars API[^0-9]*//p' "$ROOT/docs/api.md")
check "docs/api.md title version" "$api_version" "$version"

notes_version=$(sed -n '1s/^# lua-polars \([0-9][0-9.]*\)$/\1/p' \
  "$ROOT/RELEASE_NOTES.md")
check "RELEASE_NOTES.md title version" "$notes_version" "$version"

echo "version check: $version (rockspec $rock_name, tag $rock_tag) ok"
