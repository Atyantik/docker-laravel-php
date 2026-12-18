#!/usr/bin/env bash
# Runs inside the image build. Installs what versions.json pins, and checks every
# download against its SHA256.
# Usage: install-extras.sh extensions|tools ...     tools = Composer and the MongoDB tools
set -euo pipefail

PINS=$(cd "$(dirname "$0")" && pwd)/versions.json
MINOR=$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;')
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

pin() { # <php expression using $p (all pins) and $v (this PHP version)>
  php -r '$p = json_decode(file_get_contents($argv[1]), true, 512, JSON_THROW_ON_ERROR);
          $v = $p["versions"][$argv[2]] ?? exit(1);
          '"$1" "$PINS" "$MINOR"
}

fetch() { # <url> <sha256> <file>. pecl.php.net often returns HTTP 500, so retry.
  curl -fsSL --retry 8 --retry-all-errors --retry-delay 10 -o "$3" "$1"
  echo "$2  $3" | sha256sum -c -
}

extensions() {
  # Extensions are built with phpize, because the PHP 8.6 image has no pecl command.
  pin 'foreach ($v["extensions"] as $n) {
         $e = $v["extension_overrides"][$n] ?? $p["extensions"][$n];
         echo "$n $e[url] $e[sha256]\n";
       }' > "$WORK/extensions"
  while read -r name url sha; do
    echo "== $name from $url"
    mkdir "$WORK/$name"
    fetch "$url" "$sha" "$WORK/$name.tgz"
    tar -xzf "$WORK/$name.tgz" -C "$WORK/$name"
    config=$(find "$WORK/$name" -maxdepth 2 -name config.m4)
    (cd "$(dirname "$config")" && phpize && ./configure && make -j"$(nproc)" && make install) < /dev/null
    docker-php-ext-enable "$name"
  done < "$WORK/extensions"
  if [ -f "$PHP_INI_DIR/conf.d/docker-php-ext-xdebug.ini" ]; then
    echo "xdebug.mode=off" >> "$PHP_INI_DIR/conf.d/docker-php-ext-xdebug.ini"
  fi
}

tools() {
  # Composer, using only the HTTPS Packagist repository.
  read -r version sha < <(pin 'echo $p["composer"]["version"], " ", $p["composer"]["sha256"], "\n";')
  fetch "https://getcomposer.org/download/$version/composer.phar" "$sha" /usr/local/bin/composer
  chmod 755 /usr/local/bin/composer
  composer config --global repo.packagist composer https://packagist.org

  # MongoDB Database Tools (mongodump, mongorestore and others).
  ARCH=$(dpkg --print-architecture)
  DEBIAN=$(. /etc/os-release && echo "$VERSION_CODENAME")
  read -r url sha < <(pin '$t = $p["mongodb_tools"]["'"$DEBIAN"'"]["'"$ARCH"'"]; echo "$t[url] $t[sha256]\n";')
  fetch "$url" "$sha" "$WORK/mongodb-tools.tgz"
  mkdir -p /etc/mongodb
  tar -xzf "$WORK/mongodb-tools.tgz" -C /etc/mongodb --strip-components 1
  ln -s /etc/mongodb/bin/* /usr/local/bin/
}

for step in "$@"; do "$step"; done
