#!/usr/bin/env bash
# Scan one local image for known vulnerabilities in its packages.
# Fails when a CRITICAL one has a fix available. Issues without a fix are only counted.
# PHP itself is compiled from source, so the scan does not cover it. The daily release check does.
# Usage: scripts/scan-image.sh <image>
set -euo pipefail
IMAGE=${1:?image}
# Pinned by digest. This is Trivy 0.77.0.
TRIVY=aquasec/trivy@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

# The scanner gets a file, not access to Docker.
docker save "$IMAGE" -o "$DIR/image.tar"
docker run --rm -v "$DIR:/scan" -v laravel-php-trivy:/root/.cache "$TRIVY" image \
  --quiet --scanners vuln --timeout 20m --format json --output /scan/report.json --input /scan/image.tar

report() { docker run --rm -i --entrypoint cat -v "$DIR:/scan:ro" "$TRIVY" /scan/report.json; }
report | jq -r --arg image "$IMAGE" '
  [.Results[]?.Vulnerabilities[]?] as $all
  | def count($s): [$all[] | select(.Severity == $s)] | "\(map(.VulnerabilityID) | unique | length) \($s | ascii_downcase) (\(map(select(.FixedVersion // "" != "") | .VulnerabilityID) | unique | length) fixable)";
  "scan \($image): \(count("CRITICAL")), \(count("HIGH"))"' | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
fixable=$(report | jq -r '[.Results[]?.Vulnerabilities[]? | select(.Severity == "CRITICAL" and (.FixedVersion // "") != "")
  | "\(.VulnerabilityID) \(.PkgName) \(.InstalledVersion), fixed in \(.FixedVersion)"] | unique[]')
[ -z "$fixable" ] || { printf 'FAIL %s has critical vulnerabilities with a fix:\n%s\n' "$IMAGE" "$fixable" >&2; exit 1; }
