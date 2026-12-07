#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")"

if [ $# -gt 0 ]; then
  nvfetcher -f "^$1\$"
else
  nvfetcher
fi

# The same value as lib.fakeHash
fake="sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
hashes=vendor-hashes.json
backup=$(mktemp)
log=$(mktemp)
cp "$hashes" "$backup"

# Leave the old hashes in place if anything fails
cleanup() {
  status=$?
  if [ "$status" -ne 0 ]; then
    cp "$backup" "$hashes"
  fi
  rm -f "$backup" "$log"
}
trap cleanup EXIT

set_hash() {
  local updated
  updated=$(jq -S --arg name "$1" --arg hash "$2" '.[$name] = $hash' "$hashes")
  printf '%s\n' "$updated" > "$hashes"
}

# Drop the hashes of removed extensions
names=$(jq -r 'keys[]' _sources/generated.json)
pruned=$(jq -S --slurpfile sources _sources/generated.json \
  'with_entries(select(.key as $name | $sources[0] | has($name)))' "$hashes")
printf '%s\n' "$pruned" > "$hashes"

for name in $names; do
  if [ $# -gt 0 ] && [ "$name" != "$1" ]; then
    continue
  fi

  # Always start from the fake hash. With the old one, Nix would reuse the old
  # modules from its store even if go.mod had changed.
  echo "Computing the vendor hash of $name"
  set_hash "$name" "$fake"

  if nix build ".#$name.goModules" --no-link > "$log" 2>&1; then
    echo "error: building $name with a fake hash should have failed" >&2
    exit 1
  fi

  hash=$(sed -n 's/^[[:space:]]*got:[[:space:]]*\(sha256-[^[:space:]]*\)$/\1/p' "$log")
  if [ -z "$hash" ]; then
    cat "$log" >&2
    echo "error: could not compute the vendor hash of $name" >&2
    exit 1
  fi

  set_hash "$name" "$hash"
done
