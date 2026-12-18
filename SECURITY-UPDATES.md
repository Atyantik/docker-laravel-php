# Security updates

When PHP ships a security release, every tag of `atyantik/laravel-php` has to be rebuilt on the new official base image. This file is the checklist.

## Tags

| PHP | Tags | Notes |
|---|---|---|
| 8.2 | `8.2-bookworm`, `8.2-bullseye`, `8.2.<patch>-bookworm` | PHP support ends on 31 December 2026. 8.2.37 is the last planned release. |
| 8.3 | `8.3-bookworm`, `8.3-bullseye`, `8.3.<patch>-bookworm`, `8.3-trixie`, `8.3.<patch>-trixie` | |
| 8.4 | `8.4-bookworm`, `8.4-bullseye`, `8.4.<patch>-bookworm`, `8.4-trixie`, `8.4.<patch>-trixie` | |
| 8.5 | `8.5-bookworm`, `8.5.<patch>-bookworm`, `latest`, `8.5-trixie`, `8.5.<patch>-trixie` | No `-bullseye` tag, on purpose. |
| 8.6 | `8.6-preview` | Not for production. See below. |

- **`-trixie` tags are Debian 13.** They have no compiler or development packages. All other tags, `latest` included, are Debian 12. The `-bullseye` tags are kept for old client files and point at the same image. The official `php:*-bullseye` images stopped updating in Aug 2025.
- **`<patch>-bookworm` and `<patch>-trixie` tags never change.** Pinning them shows every bump in git, but they do not get the weekly Debian fixes. Clients who want those use a tag such as `8.4-trixie`.

## Files

- `versions.json`: PHP versions, extension versions, checksums and tags. This is the only file to edit for a normal release.
- `Dockerfile`: PHP 8.3 and newer on Debian 12. `Dockerfile.trixie`: the same on Debian 13. `Dockerfile.8.2`: PHP 8.2, which has fewer extensions.
- `scripts/build.sh <build> <arch>`: builds, tests and scans one image, for example `8.4-trixie arm64`. It never pushes.
- `scripts/test-image.sh`: checks the PHP version, CPU type, startup warnings, extension list, `php-fpm -t`, a real PHP-FPM request and the bundled tools. The request also checks that the JIT and Xdebug are off.
- `scripts/scan-image.sh`: scans the image's packages with Trivy. It fails when a critical vulnerability has a fix. It does not cover PHP itself, which is compiled from source.
- `tests/modules/<minor>.txt`: the expected extension list. Change it only when you mean to add or remove an extension.
- `README.md` and `DOCKERHUB.md`: the public documentation. `DOCKERHUB.md` is the text of the Docker Hub page. Docker Hub does not read it from here, so paste it there after a change.
- The old `php8.x` branches are no longer used. All versions are built from master.

## Release steps

1. A daily GitHub check opens an issue when php.net has a newer version.
2. Wait until the official `php:<patch>-fpm-bookworm` image has amd64 and arm64. This takes a few hours after the PHP release.
3. Change every `php` value that is out of date, including the `-trixie` ones, in `versions.json` and open a pull request. GitHub builds and tests every version on both architectures.
4. Merge it. Then run the **Build images** workflow on master with **publish** ticked: `gh workflow run build.yml --ref master -f publish=true`.
5. Approve the `docker-hub` environment when every build has passed. The job pushes the tested images and reads the tags back.
6. Tell clients to rebuild with `--pull` and redeploy. Nobody is patched until they do.

If GitHub Actions is down, run `docker login` and then `./release.sh 8.2 8.3 8.4 8.5 8.3-trixie 8.4-trixie 8.5-trixie` on master.

## Weekly rebuild

Every Monday at 03:23 UTC the **Build images** workflow rebuilds all versions except previews, to pick up Debian fixes. Approve it in the `docker-hub` environment to publish. If nobody does, the next weekly run replaces it. A run built before the last change on master refuses to publish.

## Setup on GitHub

The `docker-hub` environment needs a required reviewer, a rule that allows only master, and two secrets: `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (read and write). GitHub turns off the daily check and the weekly rebuild after 60 days without a commit, so turn them on again if that happens.

## Rollback

The digests from before each release are in the summary of the workflow run and in its `release-log` file, kept for 90 days. `release.sh` writes them to `release-log/<patch>-<debian>.txt`.

`docker buildx imagetools create -t atyantik/laravel-php:<tag> atyantik/laravel-php@<previous digest>`

## PHP 8.6 preview

On 18 December 2026 the stable releases of memcached, redis, apcu, imagick and xdebug did not build on PHP 8.6. The preview uses a redis release candidate and fixed development commits of the other four. When stable releases support 8.6, remove `extension_overrides` and `preview` from `versions.json` and change the alias to `8.6-bookworm`. The official 8.6 image is a thread safe (ZTS) build.

## Removing tags

Keep a tag if it was pulled in the last 6 months. The last pull date of every tag is at `https://hub.docker.com/v2/repositories/atyantik/laravel-php/tags?page_size=100`, as `tag_last_pulled`. It does not show who pulled it.

A deleted tag cannot be restored from Docker Hub, so save a copy first, with `skopeo copy --all --preserve-digests`. Then update the removed tags in `README.md` and `DOCKERHUB.md`.

## History

- **2026-10-21:** 8.2.35 / 8.3.36 / 8.4.27 / 8.5.12, for CVE-2026-109618 and CVE-2026-109619. The images moved to bookworm.
- **2026-11-19:** 8.2.36 / 8.3.37 / 8.4.28 / 8.5.13, the PHP security release that includes CVE-2026-115560.
- **2026-12-18:** 8.2.37 / 8.3.38 / 8.4.29 / 8.5.14, the PHP security release of 17 December with 15 CVEs. First release from GitHub Actions. Added `8.6-preview`.
- **2026-12-18:** Added the Debian 13 (`-trixie`) images. Deleted 11 old tags: `8.1`, `8.2` and their `-amd64` and `-arm64` versions, and all 7.x tags. They dated from 2019 to 2023. Copies were saved first.
