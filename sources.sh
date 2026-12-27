#!/usr/bin/env bash
# Download the release in usbeehive.spec and vendor its crates into build/src.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
image=localhost/usbeehive-obs-tools
version="$(awk '$1 == "Version:" {print $2; exit}' usbeehive.spec)"
tarball="usbeehive-$version.tar.gz"

if [[ -s "build/src/$tarball" && -s build/src/vendor.tar.zst ]]; then
  echo "Sources for $version are already in build/src"
  exit 0
fi
podman build -q -t "$image" - <Containerfile >/dev/null
rm -rf build/src
mkdir -p build/src
curl -fsSL -o "build/src/$tarball" \
  "https://github.com/abrauchli/usbeehive/archive/refs/tags/v$version.tar.gz"
# Keep the crate versions of upstream's Cargo.lock
podman run --rm --security-opt label=disable -v "$PWD/build/src:/src" -w /src "$image" \
  /usr/lib/obs/service/cargo_vendor --src "/src/$tarball" --outdir /src \
  --compression zst --update false --respect-lockfile true
ls -l build/src
