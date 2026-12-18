#!/usr/bin/env bash
# Check one built image. Usage: scripts/test-image.sh <image> <minor> <amd64|arm64>
set -euo pipefail
IMAGE=${1:?image}
MINOR=${2:?minor, e.g. 8.4}
ARCH=${3:?amd64 or arm64}
cd "$(dirname "$0")/.."
PHP=$(jq -er --arg m "$MINOR" '.versions[$m].php' versions.json)
CONTAINER=
trap '[ -z "$CONTAINER" ] || docker rm -f "$CONTAINER" >/dev/null' EXIT
fail() { echo "FAIL $MINOR $ARCH: $*" >&2; [ -z "$CONTAINER" ] || docker logs "$CONTAINER" >&2; exit 1; }
pass() { echo "ok   $MINOR $ARCH: $*"; }

# Start the image as clients do, with its own command.
CONTAINER=$(docker run -d --platform "linux/$ARCH" "$IMAGE")
docker cp -q tests "$CONTAINER:/tests"
run() { docker exec "$CONTAINER" "$@"; }

got=$(run php -r 'echo PHP_VERSION;')
[ "$got" = "$PHP" ] || fail "PHP is $got, expected $PHP"
pass "PHP $got"

case "$ARCH:$(run uname -m)" in
  amd64:x86_64 | arm64:aarch64) pass "CPU type" ;;
  *) fail "wrong CPU type: $(run uname -m)" ;;
esac

noise=$(run php -d display_errors=stderr -d display_startup_errors=1 -d error_reporting=-1 -r ';' 2>&1) || fail "php does not start: $noise"
[ -z "$noise" ] || fail "PHP startup messages: $noise"
pass "no startup warnings"

run php -m | grep -v '^\[' | grep . | LC_ALL=C sort -u | diff "tests/modules/$MINOR.txt" - || fail "extension list differs from tests/modules/$MINOR.txt"
pass "extension list"

run php-fpm -t >/dev/null 2>&1 || fail "php-fpm -t"
pass "php-fpm -t"

for _ in $(seq 30); do
  run php -r 'exit(@fsockopen("127.0.0.1", 9000) ? 0 : 1);' && break
  sleep 1
done
got=$(run php /tests/fpm-request.php /tests/app.php ping=pong) || fail "no answer from PHP-FPM"
[ "$got" = "ok $PHP" ] || fail "PHP-FPM request: $got"
pass "PHP-FPM request"

TOOLS="composer mongodump mongorestore jpegoptim optipng pngquant gifsicle"
[ "$MINOR" = 8.2 ] || TOOLS="$TOOLS convert psql git"
for tool in $TOOLS; do
  out=$(run "$tool" --version 2>&1) || fail "$tool does not run: $out"
done
pass "tools: $TOOLS"
