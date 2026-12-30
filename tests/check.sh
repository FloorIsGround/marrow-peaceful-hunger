#!/usr/bin/env bash
# Run against the SDK selected by the current Marrow installation.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export MARROW_SDK="${MARROW_SDK:-$(marrow sdk path)}"
marrow --version
blood --version
cd "$tmp"

# Use Blood directly as well as Marrow's staging. Only the temporary workspace
# needs the manifest exclusion relative to the workspace root.
mkdir sdk
cp -R "$MARROW_SDK/." sdk/
cp -R "$root/mod" sdk/mod
sed 's/members: \[/members: ["mod",/' "$MARROW_SDK/workspace.blood" > sdk/workspace.blood
sed 's|"marrow.blood"|"mod/marrow.blood"|' "$root/mod/package.blood" > sdk/mod/package.blood
(
    cd sdk
    blood check --db "$tmp/blood" peaceful_hunger
    blood lint --db "$tmp/blood" peaceful_hunger
    blood test --db "$tmp/blood" --engine native peaceful_hunger
    blood test --db "$tmp/blood" --engine native --seeds 128 peaceful_hunger
)

mkdir pure
cp "$root"/mod/rules*.blood "$root/tests/bench.blood" pure/
printf '%s\n' 'Package { name: "peaceful_hunger", caps: [], deps: [] }' > pure/package.blood
(
    cd pure
    blood check --db "$tmp/rules"
    blood lint --db "$tmp/rules"
    blood test --db "$tmp/rules" --engine native
    blood test --db "$tmp/rules" --engine native --seeds 128
    blood bench --db "$tmp/rules" --samples 9 --warmup-ms 40 --min-ms 60
)

marrow check "$root/mod" --db "$tmp/check" --strict-wiring --sandbox --blood
marrow test "$root/mod" --db "$tmp/test" --engine native
marrow e2e --dir "$root/tests/scenarios" --validate --strict-input
marrow pack "$root/mod" --db "$tmp/packdb" -o "$tmp/pack"
marrow inspect "$tmp"/pack/*.marrow
marrow fuse "$root/mod" --db "$tmp/fuse" --compile --sandbox --check-sides -o test.clot
marrow inspect test.clot
marrow fuzz --clot test.clot --runs 100 --steps 100 --fault-rate 0.05 --seed 1034453
