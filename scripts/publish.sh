#!/usr/bin/env bash
# Push images that scripts/build.sh already built and tested on this machine.
# Usage: scripts/publish.sh <build> [<build> ...]      Needs "docker login" first.
#
# For each version, in the order given:
#   1. saves the digests of the current tags to release-log/<patch>-<debian>.txt, for rollback
#   2. pushes <alias>-amd64 and <alias>-arm64 for each alias in versions.json (not for "latest")
#   3. joins both into the aliases and the <patch>-<debian> tag
#   4. reads the tags back from Docker Hub
# An existing <patch>-<debian> tag is never replaced. Previews get no <patch>-<debian> tag.
set -euo pipefail
[ $# -gt 0 ] || { echo "usage: $0 <build> [<build> ...]" >&2; exit 1; }
cd "$(dirname "$0")/.."
REPO=$(jq -er .repository versions.json)
mkdir -p release-log

digest() { # <tag> -> its digest, or "none" if the tag does not exist. Stops on any other error.
  local out
  if out=$(docker buildx imagetools inspect "$REPO:$1" --format '{{.Manifest.Digest}}' 2>&1); then
    echo "$out"
  elif grep -qi 'not found' <<< "$out"; then
    echo none
  else
    echo "cannot read $REPO:$1: $out" >&2
    return 1
  fi
}

arches() { # <tag> -> "amd64 arm64"
  docker buildx imagetools inspect "$REPO:$1" --raw |
    jq -r '[.manifests[].platform | select(.os == "linux") | .architecture] | sort | join(" ")'
}

# Check that every image is here before pushing anything.
for BUILD in "$@"; do
  PHP=$(jq -er --arg b "$BUILD" '.versions[$b].php' versions.json)
  for ARCH in amd64 arm64; do
    got=$(docker image inspect "laravel-php-build:$BUILD-$ARCH" --format '{{.Architecture}} {{json .Config.Env}}')
    [[ "$got" == "$ARCH "*"\"PHP_VERSION=$PHP\""* ]] || { echo "laravel-php-build:$BUILD-$ARCH is not PHP $PHP for $ARCH" >&2; exit 1; }
  done
done

for BUILD in "$@"; do
  PHP=$(jq -er --arg b "$BUILD" '.versions[$b].php' versions.json)
  DEBIAN=$(jq -er --arg b "$BUILD" '.versions[$b].debian' versions.json)
  PREVIEW=$(jq -r --arg b "$BUILD" '.versions[$b].preview // false' versions.json)
  LOG=release-log/$PHP-$DEBIAN.txt
  log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$LOG"; }
  log "publish $REPO $PHP from $(git rev-parse --short HEAD)"

  TAGS=()
  SOURCES=()
  while read -r alias; do
    old=$(digest "$alias")
    log "previous $alias: $old"
    TAGS+=("$alias")
    [ "$alias" != latest ] || continue
    for ARCH in amd64 arm64; do
      docker tag "laravel-php-build:$BUILD-$ARCH" "$REPO:$alias-$ARCH"
      docker push -q "$REPO:$alias-$ARCH"
    done
    [ ${#SOURCES[@]} -gt 0 ] || SOURCES=("$REPO:$alias-amd64" "$REPO:$alias-arm64")
  done < <(jq -r --arg b "$BUILD" '.versions[$b].aliases[]' versions.json)

  if [ "$PREVIEW" = false ]; then
    old=$(digest "$PHP-$DEBIAN")
    if [ "$old" = none ]; then TAGS+=("$PHP-$DEBIAN"); else log "$PHP-$DEBIAN already exists ($old), not replaced"; fi
  fi

  ARGS=()
  for tag in "${TAGS[@]}"; do ARGS+=(-t "$REPO:$tag"); done
  docker buildx imagetools create "${ARGS[@]}" "${SOURCES[@]}"

  for tag in "${TAGS[@]}"; do
    got=$(arches "$tag")
    log "published $tag: $got $(digest "$tag")"
    [ "$got" = "amd64 arm64" ] || { log "$tag does not have both architectures"; exit 1; }
  done
done
