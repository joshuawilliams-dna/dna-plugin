#!/usr/bin/env bash
# DNA plugin: clean-install check.
# Installs `dna` from the joshuawilliams-dna/dna-plugin marketplace into a
# throwaway Claude config directory, prints the installed name and version, and
# removes the directory again. Your real Claude config is never touched.
# Needs no arguments. Exits non-zero on any failure.
#
#   scripts/clean-install-check.sh
#
# Requires the `claude` CLI and git read access to the (private) repo, for
# example `gh auth login && gh auth setup-git`.

set -euo pipefail

MARKETPLACE="joshuawilliams-dna/dna-plugin"
PLUGIN="dna"

fail() {
  echo "clean-install-check: FAIL: $*" >&2
  exit 1
}

command -v claude >/dev/null 2>&1 || fail "the claude CLI is not on PATH"

tmp=$(mktemp -d) || fail "could not create a temp directory"
trap 'rm -rf "$tmp"' EXIT

# A fresh config dir: no marketplaces, no plugins, no settings.
export CLAUDE_CONFIG_DIR="$tmp"

echo "Installing $PLUGIN from $MARKETPLACE into a clean config dir..."
claude plugin install "$PLUGIN" --marketplace "$MARKETPLACE" \
  || fail "claude plugin install failed (is git read access to $MARKETPLACE set up?)"

# `claude plugin list` prints "<name>@<marketplace>" then an indented "Version: x.y.z".
listing=$(claude plugin list) || fail "claude plugin list failed"
version=$(printf '%s\n' "$listing" | awk -v p="$PLUGIN@" '
  index($0, p) { found = 1; next }
  found && /Version:/ { print $2; exit }
')
[ -n "$version" ] || fail "$PLUGIN is not in the installed plugin list"

echo "OK: installed $PLUGIN version $version"
