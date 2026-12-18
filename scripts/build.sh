#!/usr/bin/env bash
# Build and test one image. Nothing is pushed.
# Usage: scripts/build.sh <minor> <amd64|arm64>
set -euo pipefail
MINOR=${1:?minor, e.g. 8.4}
ARCH=${2:?amd64 or arm64}
cd "$(dirname "$0")/.."
PHP=$(jq -er --arg m "$MINOR" '.versions[$m].php' versions.json)
FILE=$(jq -er --arg m "$MINOR" '.versions[$m].dockerfile' versions.json)
IMAGE=laravel-php-build:$MINOR-$ARCH

docker buildx build --platform "linux/$ARCH" --pull --load --provenance=false \
  --build-arg "PHP_VERSION=$PHP" -f "$FILE" -t "$IMAGE" .
scripts/test-image.sh "$IMAGE" "$MINOR" "$ARCH"
