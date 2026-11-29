#!/bin/sh
# Install Kix for a CI job and put it on PATH.
#
# Picks the version from $KIX_VERSION, or else from the release tag that
# $KIX_FLAKE_LOCK records for the project's flake input `kix`, as Kix itself
# does. A minor such as 0.8 becomes the newest 0.8 release in the kix.run
# release index. The official install script then downloads it and checks it
# against the release's signed SHA256SUMS.
#
# Environment:
#   KIX_VERSION     an exact version (0.8.3, 0.9.0-rc.1) or a minor (0.8)
#   KIX_FLAKE_LOCK  the flake.lock to read when KIX_VERSION is empty
#   KIX_SOURCE      where releases come from (default: https://kix.run)
#   KIX_HOME        where Kix is installed; bin/ holds the kix link
#   GITHUB_PATH, GITHUB_ENV, GITHUB_OUTPUT   set by the runner
set -eu

fail() {
  printf 'setup-kix: %s\n' "$*" >&2
  exit 1
}

source=${KIX_SOURCE:-https://kix.run}
version=${KIX_VERSION:-}

if [ -z "$version" ]; then
  [ -f "$KIX_FLAKE_LOCK" ] || fail "no version input and no $KIX_FLAKE_LOCK. Run kix upgrade to lock the Kix library and commit flake.lock, or pass version"
  command -v jq >/dev/null || fail "jq is not installed, and setup-kix needs it to read $KIX_FLAKE_LOCK. Install jq, or pass version"
  ref=$(jq -r '
    (.root // "root") as $root
    | .nodes[$root].inputs.kix as $key
    | if ($key | type) == "string" then .nodes[$key].original.ref // "" else "" end
  ' "$KIX_FLAKE_LOCK") || fail "$KIX_FLAKE_LOCK is not valid JSON"
  ref=${ref#refs/tags/}
  case $ref in
    v[0-9]*.[0-9]*.[0-9]*) version=${ref#v} ;;
    *) fail "$KIX_FLAKE_LOCK does not pin the flake input kix to a Kix release tag such as v0.10.0, so it names no version of Kix. Pass version" ;;
  esac
fi

# A minor has one dot and no suffix. Prereleases never match a minor, as in
# Kix itself.
case $version in
  *.*.* | *-*) ;;
  *.*)
    minor=$version
    version=$(curl -fsSL --retry 3 "$source/releases/index.json" |
      sed -n 's/.*"version":[[:space:]]*"\([^"]*\)".*/\1/p' |
      grep -v -- - |
      grep "^$(printf '%s' "$minor" | sed 's/\./\\./g')\." |
      sort -t. -k1,1n -k2,2n -k3,3n |
      tail -n 1) || true
    [ -n "$version" ] || fail "$source has no Kix $minor release yet. Name an exact version, such as a prerelease"
    ;;
  *) fail "$version is not a Kix version. Write one such as 0.8, 0.8.3 or 0.9.0-rc.1" ;;
esac

bindir=$KIX_HOME/bin
mkdir -p "$bindir"
curl -fsSL --retry 3 "$source/install" |
  KIX_VERSION=$version KIX_INSTALL_DIR=$bindir XDG_DATA_HOME=$KIX_HOME/share sh

# Run the new Kix with the settings later steps get, so it never installs
# another version into the home directory.
XDG_DATA_HOME=$KIX_HOME/share KIX_AUTO_INSTALL=0 "$bindir/kix" --version

echo "$bindir" >>"$GITHUB_PATH"
# Kix looks for installed versions under $XDG_DATA_HOME/kix, so later steps
# find the version installed here.
echo "XDG_DATA_HOME=$KIX_HOME/share" >>"$GITHUB_ENV"
# The job runs the Kix it set up, never one it downloads halfway through.
echo "KIX_AUTO_INSTALL=0" >>"$GITHUB_ENV"
echo "version=$version" >>"$GITHUB_OUTPUT"
