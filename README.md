# Laravel PHP Docker images

[![Docker Hub](https://img.shields.io/badge/Docker-Hub-blue)](https://hub.docker.com/r/atyantik/laravel-php)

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
| 8.6 | none | `8.6-preview` | For testing only. Do not use it in production. |

- **Which one to use:** for a new project, use `8.5-trixie` or `8.4-trixie`. The Debian 13 images leave out compilers and development packages, so they have fewer known vulnerabilities. They use ImageMagick 7, and the Debian 12 images use ImageMagick 6.
- **Tags that move:** the tags in the table get new PHP releases and a weekly rebuild with Debian fixes.
- **Tags that never change:** each release also gets a tag with the full version, such as `8.4.29-bookworm` or `8.4.29-trixie`. These do not get later fixes.
- **`-bullseye` tags:** these are old names for the Debian 12 images. They no longer contain Debian 11.
- Do not use `latest` for a real site. It moves to the next PHP version when one is released.

### Removed tags

These tags were deleted on 18 December 2026 because they got no security fixes. A build that uses one of them now fails with "not found".

| Removed | Use instead |
|---|---|
| `8.2`, `8.2-amd64`, `8.2-arm64` | `8.2-bookworm` now, then move to `8.4-bookworm` |
| `8.1`, `8.1-amd64`, `8.1-arm64` | `8.4-bookworm`, after testing your app on PHP 8.4 |
| `fpm-7.3`, `fpm-7.4`, `fpm7.4`, `fpm-7.4.10-alpine3.12`, `7.4.12-fpm-alpine3.12` | `8.4-bookworm`, after upgrading your app |

## Keep your site patched

A new image does not change a running site. After a PHP security release, rebuild and redeploy:

```bash
docker compose build --pull
docker compose up -d
docker compose exec app php -v
```

The last command shows the PHP version that is running. `app` is the name of the PHP service in the examples below. If you use the image directly, without a Dockerfile of your own, run `docker compose pull` in place of the first command.

## What is inside

**PHP extensions in every image:** exif, gd (JPEG, PNG and FreeType), intl, mbstring, mongodb, mysqli, OPcache, pcntl, pdo_mysql, pdo_pgsql, pdo_sqlite, redis, sodium, zip, and the standard PHP extensions.

**Also in PHP 8.3 and newer:** apcu, gmp, imagick, memcached, soap, Xdebug, and git. Xdebug is off by default.

**Tools:** Composer and the MongoDB database tools such as `mongodump`. The MongoDB server and shell are not included.

To see the full list for an image:

```bash
docker run --rm atyantik/laravel-php:8.4-bookworm php -m
```

## Use it in your project

```dockerfile
FROM atyantik/laravel-php:8.4-bookworm

WORKDIR /var/www/html
COPY . .
RUN composer install --no-dev --optimize-autoloader
RUN chown -R www-data:www-data storage bootstrap/cache
```

The image runs PHP-FPM on port 9000. PHP-FPM does not speak HTTP, so you cannot open that port in a browser. Put a web server such as nginx in front of it, as the examples do.

To turn on Xdebug while developing, set the environment variable `XDEBUG_MODE=debug`.

To add an extension, install the Debian packages it needs and then run `docker-php-ext-install`.

## Examples

### Any PHP application

`example/general/` runs PHP-FPM and nginx.

```bash
cd example/general
docker compose up -d
```

Open http://localhost:8080.

### Laravel, local development

`example/laravel/compose.yml` runs PHP with Vite, nginx, PostgreSQL, Redis, Memcached, Mailpit, pgAdmin, SeaweedFS for S3 file storage, and Laravel Horizon for queues.

1. Install the two packages the example needs:
   ```bash
   composer require laravel/horizon league/flysystem-aws-s3-v3
   php artisan horizon:install
   ```
2. Copy `compose.yml` and the `docker/` folder from `example/laravel/` to the root of your project.
3. Copy the settings from `example/laravel/.env.example` to your `.env`. Keep your own `APP_KEY`, or make one with `php artisan key:generate`.
4. Add `trustProxies` to your `bootstrap/app.php` and the `server.hmr` block to your `vite.config.js`. Both are shown in `example/laravel/`.
5. Add `dev-data` to your `.gitignore`. The databases and files are kept there.
6. Start it:
   ```bash
   docker compose up -d
   ```

| Service | Address |
|---|---|
| Site | http://localhost:3002 |
| Mailpit | http://localhost:8025 |
| pgAdmin | http://localhost:5051 |
| SeaweedFS admin page | http://localhost:5053, user `admin`, password from `AWS_SECRET_ACCESS_KEY` |

- **HTTPS:** the sample `.env` uses `https://laravel.localhost`, and Vite uses `https://hmr.localhost`. For these, install [Caddy](https://caddyserver.com) on your computer and run `caddy run` with the sample `Caddyfile`.
- **Email:** the sample writes email to the Laravel log. To see it in Mailpit, set `MAIL_MAILER=smtp`.
- This setup has weak default passwords and open ports. Use it only on your own computer.

### Laravel, staging

`example/laravel/compose.staging.yml` runs the same services on one server, without Vite, Mailpit and pgAdmin.

1. Install the two packages from step 1 above.
2. Copy `compose.staging.yml`, `.dockerignore` and the `docker/` folder to the root of your project.
3. Copy `.env.staging.example` to `.env` on the server and fill in every empty value. The containers do not start without the passwords.
4. Start it:
   ```bash
   docker compose -f compose.staging.yml up -d --build
   ```

- **Address:** the site runs on port 3002 over plain HTTP. Put a proxy with an SSL certificate in front of it before you open it to the internet.
- **Permissions:** PHP and the queue worker run as `www-data` and can write only to `storage` and `bootstrap/cache`.
- **Data:** the databases and files are kept in `../staging-data`, next to the project folder. Back this folder up.
- **Production:** treat this as a starting point for a staging server. It runs everything on one machine and has no backups.

### File storage

Both Laravel examples use [SeaweedFS](https://github.com/seaweedfs/seaweedfs) for S3 file storage, because the MinIO image was removed from Docker Hub. The bucket named in `AWS_BUCKET` is created at the first start.

- **Moving from MinIO:** SeaweedFS cannot read MinIO data folders. Copy your files from the old server to the new one with an S3 tool such as `rclone` before you switch. The new data goes to a separate `seaweedfs` folder, so the old one is not touched.
- **First upload:** the first upload after a start can take several seconds.

## Build it yourself

You need Docker with Buildx, and `jq`.

```bash
git clone https://github.com/Atyantik/docker-laravel-php.git
cd docker-laravel-php
scripts/build.sh 8.4 arm64   # or amd64
```

This builds, tests and scans `laravel-php-build:8.4-arm64` without pushing it. Versions are set in `versions.json`. The release steps are in [SECURITY-UPDATES.md](SECURITY-UPDATES.md).

## Links

- [Docker Hub](https://hub.docker.com/r/atyantik/laravel-php)
- [Report a problem](https://github.com/Atyantik/docker-laravel-php/issues)
- Made by [Atyantik Technologies](https://atyantik.com)
