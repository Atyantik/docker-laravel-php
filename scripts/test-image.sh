#!/usr/bin/env bash
# Check one built image. Usage: scripts/test-image.sh <image> <build> <amd64|arm64>
# <build> is a key in versions.json, such as 8.4 or 8.4-trixie.
set -euo pipefail
IMAGE=${1:?image}
BUILD=${2:?build, e.g. 8.4 or 8.4-trixie}
MINOR=${BUILD%%-*}
ARCH=${3:?amd64 or arm64}
cd "$(dirname "$0")/.."
PHP=$(jq -er --arg b "$BUILD" '.versions[$b].php' versions.json)
DEBIAN=$(jq -er --arg b "$BUILD" '.versions[$b].debian' versions.json)
CONTAINER=
trap '[ -z "$CONTAINER" ] || docker rm -f "$CONTAINER" >/dev/null' EXIT
fail() { echo "FAIL $BUILD $ARCH: $*" >&2; [ -z "$CONTAINER" ] || docker logs "$CONTAINER" >&2; exit 1; }
pass() { echo "ok   $BUILD $ARCH: $*"; }

# Start the image as clients do, with its own command.
CONTAINER=$(docker run -d --platform "linux/$ARCH" "$IMAGE")
docker cp -q tests "$CONTAINER:/tests"
run() { docker exec "$CONTAINER" "$@"; }

got=$(run php -r 'echo PHP_VERSION;')
[ "$got" = "$PHP" ] || fail "PHP is $got, expected $PHP"
pass "PHP $got"

run grep -q "^VERSION_CODENAME=$DEBIAN$" /etc/os-release || fail "not Debian $DEBIAN"
pass "Debian $DEBIAN"

case "$ARCH:$(run uname -m)" in
  amd64:x86_64 | arm64:aarch64) pass "CPU type" ;;
  *) fail "wrong CPU type: $(run uname -m)" ;;
esac

if [ "$DEBIAN" = trixie ]; then
  left=$(run dpkg-query -W -f '${Package} ${db:Status-Abbrev}\n' | awk '$2 == "ii" && $1 ~ /(-dev|^gcc|^g[+][+]|^make)$/ {print $1}')
  [ -z "$left" ] || fail "build packages left in the image: $left"
  pass "no build packages"
fi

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
