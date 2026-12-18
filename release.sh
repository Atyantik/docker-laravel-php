#!/usr/bin/env bash
# Fallback for when GitHub Actions cannot publish: build, test, scan and publish from this machine.
# Usage: docker login, then ./release.sh 8.2 8.3 8.4 8.5
# Versions and tags come from versions.json. The normal way is in SECURITY-UPDATES.md.
# On an Apple silicon Mac the emulated amd64 build takes about 30 minutes per version.
set -euo pipefail
[ $# -gt 0 ] || { echo "usage: $0 <build> [<build> ...]" >&2; exit 1; }
cd "$(dirname "$0")"

# Publish only what is on GitHub.
git fetch -q origin master
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/master)" ] || { echo "check out the latest origin/master first" >&2; exit 1; }
git diff --quiet HEAD || { echo "there are uncommitted changes" >&2; exit 1; }

FREE_GB=$(docker run --rm busybox df -k / | awk 'NR==2{print int($4/1048576)}')
[ "$FREE_GB" -ge 25 ] || { echo "Docker has ${FREE_GB} GB free and needs 25. Run docker builder prune." >&2; exit 1; }

for BUILD in "$@"; do
  for ARCH in arm64 amd64; do scripts/build.sh "$BUILD" "$ARCH"; done
  scripts/publish.sh "$BUILD"
done
