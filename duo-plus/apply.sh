#!/usr/bin/env bash
# Apply only to the revision used for the stock Duo build, never a moving branch.
set -euo pipefail
files=$(cd "$(dirname "$0")" && pwd)
test "$(git rev-parse HEAD)" = 741a8c43729eb94aa598090ee062b2998d2991a1
git apply --whitespace=error-all "$files/corners.patch"
git diff --stat -- VoidLink
