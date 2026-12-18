PHP-FPM images for Laravel, for PHP 8.2 to 8.5, on AMD64 and ARM64. They include the PHP extensions Laravel projects usually need, Composer, and the MongoDB backup tools.

```dockerfile
FROM atyantik/laravel-php:8.4-bookworm
```

## Tags

| PHP | Debian 13 | Debian 12 | Notes |
|---|---|---|---|
| 8.5 | `8.5-trixie` | `8.5-bookworm`, `latest` | |
| 8.4 | `8.4-trixie` | `8.4-bookworm`, `8.4-bullseye` | |
| 8.3 | `8.3-trixie` | `8.3-bookworm`, `8.3-bullseye` | |
| 8.2 | none | `8.2-bookworm`, `8.2-bullseye` | PHP support ends on 31 December 2026. Please upgrade. |
| 8.6 | none | `8.6-preview` | For testing only. |

- For a new project, use `8.5-trixie` or `8.4-trixie`. They leave out compilers and development packages, so they have fewer known vulnerabilities.
- The tags above get new PHP releases and a weekly rebuild with Debian fixes.
- Tags with a full version, such as `8.4.29-bookworm`, never change and do not get later fixes.
- The `-bullseye` tags are old names for the Debian 12 images.

## Removed tags

`8.1`, `8.2` (without `-bookworm`) and all PHP 7.3 and 7.4 tags were deleted on 18 December 2026 because they got no security fixes. Change `8.2` to `8.2-bookworm`. For the others, upgrade your app and use `8.4-bookworm`.

## Keep your site patched

A new image does not change a running site. After a PHP security release, rebuild with `docker compose build --pull` and start the containers again. Then check the version with `php -v`.

## What is inside

- **Every image:** exif, gd, intl, mbstring, mongodb, mysqli, OPcache, pcntl, pdo_mysql, pdo_pgsql, pdo_sqlite, redis, sodium, zip, and the standard PHP extensions.
- **PHP 8.3 and newer:** also apcu, gmp, imagick, memcached, soap, Xdebug, and git. Xdebug is off by default.
- **Tools:** Composer and MongoDB tools such as `mongodump`.

The image runs PHP-FPM on port 9000. It needs a web server such as nginx in front of it. Ready examples for local development and staging are on GitHub.

## Links

- [Documentation and examples](https://github.com/Atyantik/docker-laravel-php)
- [Report a problem](https://github.com/Atyantik/docker-laravel-php/issues)
- Made by [Atyantik Technologies](https://atyantik.com)
