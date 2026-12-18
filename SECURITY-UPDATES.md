# Security updates

When PHP ships a security release, every tag of `atyantik/laravel-php` has to be rebuilt on the new official base image. This file is the checklist.

## Tags

| PHP | Tags | Notes |
|---|---|---|
| 8.2 | `8.2-bookworm`, `8.2-bullseye`, `8.2.<patch>-bookworm` | PHP support ends on 31 December 2026. 8.2.37 is the last planned release. |
| 8.3 | `8.3-bookworm`, `8.3-bullseye`, `8.3.<patch>-bookworm` | |
| 8.4 | `8.4-bookworm`, `8.4-bullseye`, `8.4.<patch>-bookworm` | |
| 8.5 | `8.5-bookworm`, `8.5.<patch>-bookworm`, `latest` | No `-bullseye` tag, on purpose. |
| 8.6 | `8.6-preview` | Not for production. See below. |

- **All images are Debian 12 (bookworm).** The `-bullseye` tags are kept for old client files and point at the same image. The official `php:*-bullseye` images stopped updating in Aug 2025.
- **`<patch>-bookworm` tags never change.** Pin these in client Dockerfiles, so a bump shows in git.

## Files

- `versions.json`: PHP versions, extension versions, checksums and tags. This is the only file to edit for a normal release.
- `Dockerfile`: PHP 8.3 and newer. `Dockerfile.8.2`: PHP 8.2, which has fewer extensions.
- `scripts/build.sh <minor> <arch>`: builds and tests one image. It never pushes.
- `scripts/test-image.sh`: checks the PHP version, CPU type, startup warnings, extension list, `php-fpm -t`, a real PHP-FPM request and the bundled tools. The request also checks that the JIT and Xdebug are off.
- `tests/modules/<minor>.txt`: the expected extension list. Change it only when you mean to add or remove an extension.
- The old `php8.x-bookworm` branches are no longer used.

## Release steps

1. A daily GitHub check opens an issue when php.net has a newer version.
2. Wait until the official `php:<patch>-fpm-bookworm` image has amd64 and arm64. This takes a few hours after the PHP release.
3. Change the `php` values in `versions.json` and open a pull request. GitHub builds and tests every version on both architectures.
4. Merge it. Then run the **Build images** workflow on master with **publish** ticked: `gh workflow run build.yml --ref master -f publish=true`.
5. Approve the `docker-hub` environment when every build has passed. The job pushes the tested images and reads the tags back.
6. Tell clients to rebuild with `--pull` and redeploy. Nobody is patched until they do.

If GitHub Actions is down, run `docker login` and then `./release.sh 8.2 8.3 8.4 8.5` on master.

## Setup on GitHub

The `docker-hub` environment needs a required reviewer, a rule that allows only master, and two secrets: `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (read and write). GitHub turns off the daily check after 60 days without a commit, so turn it on again if that happens.

## Rollback

The digests from before each release are in the summary of the workflow run and in its `release-log` file, kept for 90 days. `release.sh` writes them to `release-log/<patch>.txt`.

`docker buildx imagetools create -t atyantik/laravel-php:<tag> atyantik/laravel-php@<previous digest>`

## PHP 8.6 preview

On 18 December 2026 the stable releases of memcached, redis, apcu, imagick and xdebug did not build on PHP 8.6. The preview uses a redis release candidate and fixed development commits of the other four. When stable releases support 8.6, remove `extension_overrides` and `preview` from `versions.json` and change the alias to `8.6-bookworm`. The official 8.6 image is a thread safe (ZTS) build.

## History

- **2026-10-21:** 8.2.35 / 8.3.36 / 8.4.27 / 8.5.12, for CVE-2026-109618 and CVE-2026-109619. The images moved to bookworm.
- **2026-11-19:** 8.2.36 / 8.3.37 / 8.4.28 / 8.5.13, the PHP security release that includes CVE-2026-115560.
