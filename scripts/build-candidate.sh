#!/usr/bin/env bash
# Pin the published aggregates for this candidate. The tracked daily prices
# stay bound to the source commit. No collection or publication runs here.
set -euo pipefail

stage=cf-site/open-procurement
mkdir cf-site
mkdir "$stage"
git archive HEAD:site | tar -xf - -C "$stage"
printf '/ /open-procurement/ 302\n' > cf-site/_redirects

temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
bundle="$temp/bundle.tar.gz"
curl --fail --silent --show-error --location --proto '=https' --retry 3 \
  https://github.com/CristianNichifor/open-procurement/releases/download/bundle-2026-09-10/bundle-2026-09-10.tar.gz \
  -o "$bundle"
echo "957e795368d00f3527fdfb768e6bfa7f025257d1e99b013e9ed26c50bf5893b3  $bundle" | sha256sum --check
python3 - "$bundle" "$stage" <<'PY'
import sys
import tarfile
from pathlib import Path

with tarfile.open(sys.argv[1]) as bundle:
    for member in bundle:
        path = Path(member.name)
        if not path.is_relative_to("data") or ".." in path.parts or not (
            member.isfile() or member.isdir()
        ):
            raise SystemExit(f"Unexpected bundle entry: {path}")
        if member.isfile() and (Path(sys.argv[2]) / path).exists():
            raise SystemExit(f"Bundle would overwrite a tracked file: {path}")
    bundle.extractall(sys.argv[2], filter="data")
PY
