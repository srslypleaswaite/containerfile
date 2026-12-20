#!/usr/bin/env bash
# check-opencode-version-pin.sh — keep Containerfile / Containerfile.v2 in lockstep.
#
# The two opencode-dev Containerfiles must differ ONLY in the pinned
# version (ARG OPENCODE_VERSION) and its explanatory comments. Everything
# else — base image, UF tools, entrypoint, labels — must be identical.
# Also verifies the smoke in build-push.yml asserts the major version
# pin (not just tool presence), and that the published tags match the pins.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "check-opencode-version-pin: $*" >&2; exit 1; }

v1=$(grep -E '^ARG OPENCODE_VERSION=' Containerfile | cut -d= -f2)
v2=$(grep -E '^ARG OPENCODE_VERSION=' Containerfile.v2 | cut -d= -f2)
[ "$v1" = "1.19.6" ] || fail "Containerfile pins '$v1', expected 1.19.6"
[ "$v2" = "2.6.6" ]  || fail "Containerfile.v2 pins '$v2', expected 2.6.6"
[ "${v1%%.*}" != "${v2%%.*}" ] || fail "v1 and v2 pins share a major: $v1 / $v2"

# Files must differ only in the pin comment lines and the ARG line.
if ! diff <(grep -vE '^(# Pinned opencode version|ARG OPENCODE_VERSION)' Containerfile) \
          <(grep -vE '^(# Pinned opencode version|ARG OPENCODE_VERSION)' Containerfile.v2) >/dev/null; then
  echo "check-opencode-version-pin: Containerfile and Containerfile.v2 diverged beyond the pin:" >&2
  diff <(grep -vE '^(# Pinned opencode version|ARG OPENCODE_VERSION)' Containerfile) \
       <(grep -vE '^(# Pinned opencode version|ARG OPENCODE_VERSION)' Containerfile.v2) >&2 || true
  exit 1
fi

# Smoke in build-push.yml must assert the pin, not mere presence.
grep -q 'opencode --version' .github/workflows/build-push.yml || fail "build-push.yml smoke does not run opencode --version"
grep -qF "grep -oE '[0-9]+\\.[0-9]+\\.[0-9]+'" .github/workflows/build-push.yml || fail "build-push.yml smoke does not extract the semver for the pin assertion"
grep -qF '[ "$MAJOR" = "1" ]' .github/workflows/build-push.yml || fail "build-push.yml v1 smoke lacks a major-version pin assertion"
grep -qF '[ "$MAJOR" = "2" ]' .github/workflows/build-push.yml || fail "build-push.yml v2 smoke lacks a major-version pin assertion"
grep -q "v1-${v1}" .github/workflows/build-push.yml || fail "build-push.yml lacks tag v1-${v1}"
grep -q "v2-${v2}" .github/workflows/build-push.yml || fail "build-push.yml lacks tag v2-${v2}"

echo "check-opencode-version-pin: OK (v1=${v1}, v2=${v2})"
