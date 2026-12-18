#!/usr/bin/env bash
# Build, test and scan one image. Nothing is pushed.
# Usage: scripts/build.sh <build> <amd64|arm64>     <build> is a key in versions.json, such as 8.4 or 8.4-trixie
set -euo pipefail
BUILD=${1:?build, e.g. 8.4 or 8.4-trixie}
ARCH=${2:?amd64 or arm64}
cd "$(dirname "$0")/.."
PHP=$(jq -er --arg b "$BUILD" '.versions[$b].php' versions.json)
FILE=$(jq -er --arg b "$BUILD" '.versions[$b].dockerfile' versions.json)
IMAGE=laravel-php-build:$BUILD-$ARCH

docker buildx build --platform "linux/$ARCH" --pull --load --provenance=false \
  --build-arg "PHP_VERSION=$PHP" -f "$FILE" -t "$IMAGE" .
scripts/test-image.sh "$IMAGE" "$BUILD" "$ARCH"
scripts/scan-image.sh "$IMAGE"
