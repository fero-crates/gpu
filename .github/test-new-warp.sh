#!/usr/bin/env bash
# Runs the tests in parallel on Microsoft's newer WARP (NuGet), for CI on Windows. The system's
# crashes when devices of several threads compile shaders (WARP_EXECUTION in src/hal/dx12.fr).
#
# Windows looks for d3d10warp.dll next to the program first. `fero test` runs its programs in a new
# directory each time, so they are built, and run from here.
set -euo pipefail

version=1.0.23
sha256=700769c2beeea43561f0a0e4337532fbd712be37db8a005ab72f17823f34f3f5

tmp=$(mktemp -d)
curl -fsSL --retry 5 --retry-all-errors -o "$tmp/warp.zip" \
  "https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.warp/$version/microsoft.direct3d.warp.$version.nupkg"
echo "$sha256 *$tmp/warp.zip" | sha256sum -c -
mkdir "$tmp/warp"
# (Windows' own tar reads zip files; there is no unzip.)
"$(cygpath -u "$SYSTEMROOT")/System32/tar.exe" -xf "$(cygpath -w "$tmp/warp.zip")" -C "$(cygpath -w "$tmp/warp")"

out=$(fero test --no-run 2>&1) || { echo "$out"; exit 1; }
programs=$(echo "$out" | sed -n 's/.*Executable .*(\(.*\))$/\1/p' | tr '\\' '/')
[ -n "$programs" ] || { echo "$out"; echo "no test programs"; exit 1; }
while read -r program; do
  cp "$tmp/warp/build/native/bin/x64/d3d10warp.dll" "$(dirname "$program")/"
  echo "== $program (WARP $version)"
  "$program" < /dev/null
done <<< "$programs"
