#!/usr/bin/env bash
# Record new screenshot baselines after an intentional visual change.
# Boots the desktop VM (packages.x86_64-linux.desktop-visual-screenshots),
# copies its shots into tests/baselines/ and stages them for review.
set -euo pipefail

cd "$(dirname "$0")/.."

out=$(nix build --no-link --print-out-paths -L .#desktop-visual-screenshots)

mkdir -p tests/baselines
for shot in "$out"/shots/*.png; do
  install -m 644 "$shot" tests/baselines/
done
git add tests/baselines

echo "Baselines updated in tests/baselines/. Review them (git diff --stat," \
  "open the PNGs) and commit with the change that caused them."
