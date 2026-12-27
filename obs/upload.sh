#!/usr/bin/env bash
# Create or update the OBS project and upload spec, changes and build/src.
# Runs osc in the tools container with the credentials in ~/.config/osc.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
osc=(podman run --rm --security-opt label=disable --userns keep-id -e HOME=/tmp -e OSC_CONFIG=/oscrc
  -v "$HOME/.config/osc/oscrc:/oscrc:ro" -v "$PWD:/work:ro" -w /work
  localhost/usbeehive-obs-tools osc -A https://api.opensuse.org)
user="${OBS_USER:-$("${osc[@]}" whois | cut -d: -f1)}"
project="${OBS_PROJECT:-home:$user:usbeehive}"
version="$(awk '$1 == "Version:" {print $2; exit}' usbeehive.spec)"
api="/source/$project"
put() { "${osc[@]}" api -X PUT "$@" >/dev/null; }

[[ -s "build/src/usbeehive-$version.tar.gz" ]] || { echo "Run ./sources.sh first" >&2; exit 1; }

put -d "$(sed -e "s|@PROJECT@|$project|" -e "s|@USER@|$user|" obs/project.xml)" "$api/_meta"
put -d "<package name=\"usbeehive\" project=\"$project\">
  <title>usbeehive</title>
  <description>Shows properties of USB devices and cables</description>
  <url>https://github.com/abrauchli/usbeehive</url>
</package>" "$api/usbeehive/_meta"

# Upload everything, then commit it as one revision
files=(usbeehive.spec usbeehive.changes "build/src/usbeehive-$version.tar.gz" build/src/vendor.tar.zst)
entries=""
for file in "${files[@]}"; do
  put -T "$file" "$api/usbeehive/$(basename "$file")?rev=repository"
  entries+="<entry name=\"$(basename "$file")\" md5=\"$(md5sum "$file" | cut -d' ' -f1)\"/>"
done
"${osc[@]}" api -X POST -d "<directory>$entries</directory>" \
  "$api/usbeehive?cmd=commitfilelist&comment=Update+to+$version"
echo "Status: https://build.opensuse.org/package/show/$project/usbeehive"
