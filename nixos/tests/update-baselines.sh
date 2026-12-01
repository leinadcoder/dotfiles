#!/usr/bin/env bash
# Record new screenshot baselines after an intentional visual change.
# Builds the capture-only variants of every screenshot check:
#   desktop-visual-screenshots  idle, control-centre, osd, lock
#   greeter-visual-screenshots  greeter-waiting, greeter-wrong
#   tsukimi-renders             tsukimi-{night,dawn,day,dusk}
# copies their shots into tests/baselines/ and stages them for review.
# Pass package names to record only some, e.g. `tsukimi-renders`.
set -euo pipefail

cd "$(dirname "$0")/.."

packages=("$@")
if [ ${#packages[@]} -eq 0 ]; then
  packages=(desktop-visual-screenshots greeter-visual-screenshots tsukimi-renders)
fi

mkdir -p tests/baselines
for pkg in "${packages[@]}"; do
  out=$(nix build --no-link --print-out-paths -L ".#$pkg")
  for shot in "$out"/shots/*.png; do
    install -m 644 "$shot" tests/baselines/
  done
done
git add tests/baselines

echo "Baselines updated in tests/baselines/. Review them (git diff --stat," \
  "open the PNGs) and commit with the change that caused them."
