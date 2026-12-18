#!/usr/bin/env bash
# Compare versions.json with the newest releases on php.net. Prints one line per outdated version.
set -euo pipefail
cd "$(dirname "$0")/.."
jq -r '.versions | to_entries | map("\(.key | split("-")[0]) \(.value.php)") | unique[]' versions.json | while read -r minor pinned; do
  newest=$(curl -fsSL --retry 5 "https://www.php.net/releases/index.php?json&version=$minor" | jq -er .version)
  [ "$newest" = "$pinned" ] || echo "PHP $newest is out, versions.json has $pinned"
done
