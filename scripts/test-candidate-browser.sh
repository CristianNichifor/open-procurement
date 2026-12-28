#!/usr/bin/env bash
# Run the existing static-page and offline-fallback checks on the archived UI.
set -euo pipefail
out=${1:?candidate directory required}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
tar -xzf "$out/candidate.tar.gz" -C "$tmp"
ln -s open-procurement "$tmp/site"
ln -s "$PWD/node_modules" "$tmp/node_modules"
cp playwright.config.js package.json "$tmp/"
mkdir -p "$tmp/tests/browser"
cp tests/browser/{pages,cdn-fallback}.spec.js "$tmp/tests/browser/"
cd "$tmp"
npm run test:browser -- --project=chromium
