#!/usr/bin/env sh
set -eu

version="${1:-v2.0.0}"
base="https://github.com/alexkkork/place1-movement-system/releases/download/${version}"

curl --fail --location --output Place1MovementSystem.rbxm \
  "${base}/Place1MovementSystem.rbxm"
curl --fail --location --output Place1MovementSystem.rbxm.sha256 \
  "${base}/Place1MovementSystem.rbxm.sha256"

if command -v sha256sum >/dev/null 2>&1; then
  sha256sum -c Place1MovementSystem.rbxm.sha256
else
  shasum -a 256 -c Place1MovementSystem.rbxm.sha256
fi

echo "Verified Place1MovementSystem ${version}."
