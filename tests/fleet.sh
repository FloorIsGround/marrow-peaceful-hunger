#!/usr/bin/env bash
# Each invocation targets disposable slots on an already configured Marrow fleet.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
suite=${1:?supply a suite name}
hosts=${2:?supply a comma-separated host list}
out=${3:-"$root/build/fleet/$suite"}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp -R "$root/mod" "$tmp/peaceful-hunger"
args=(--marrow-runtime 0.3.25 --hosts "$hosts" --out-dir "$out" --timeout 780 --stop-timeout 100)
if [[ $suite != control ]]; then args+=(--mod "$tmp/peaceful-hunger"); fi
forbid=('HOOK_REENTRY_SKIPPED' 'CMD_EXEC_FAIL' 'TRAP_' '[Marrow/peaceful-hunger ERROR]')

case "$suite" in
    server|configured)
        msg='3, Peaceful regeneration false'
        if [[ $suite == configured ]]; then
            args+=(--mod-config "$root/tests/config/normal.bcfg=peaceful-hunger.bcfg")
            msg='2, Peaceful regeneration true'
        fi
        config="[Marrow/peaceful-hunger INFO] Hunger difficulty $msg"
        for pattern in "${forbid[@]}"; do
            args+=(--forbid-log "$pattern" --restart-forbid-log "$pattern")
        done
        marrow-fleet run --kind server "${args[@]}" \
            --server-cmd 'difficulty peaceful' \
            --server-cmd 'gamerule minecraft:natural_health_regeneration' \
            --server-cmd 'gamerule minecraft:natural_health_regeneration false' \
            --server-cmd 'save-all flush' \
            --expect-log "$config" --expect-log 'Game rule natural_health_regeneration is currently set to true' \
            --restart-cmd 'difficulty normal' \
            --restart-cmd 'gamerule minecraft:natural_health_regeneration' \
            --restart-expect-log "$config" --restart-expect-log 'Game rule natural_health_regeneration is currently set to false'
        ;;
    multiplayer)
        mp="$root/tests/multiplayer"
        for pattern in "${forbid[@]}"; do args+=(--server-forbid-log "$pattern"); done
        marrow-fleet run --kind multiplayer --render "${FLEET_RENDER:-auto}" "${args[@]}" \
            --client "HungerA=$mp/HungerA.json" --client "HungerB=$mp/HungerB.json" \
            --server-expect-log '[Server] ph-returned' --server-expect-log '[Server] ph-hurt' \
            --server-expect-log '[Server] ph-stepped'
        ;;
    fuzz)
        marrow-fleet run --kind fuzz "${args[@]}" --seed 1034453 \
            --fuzz-runs 100 --fuzz-steps 100 --fuzz-fault-rate 0.05
        ;;
    control|survival|lethal|cadence|switch|peaceful|easy|normal)
        scenario="$root/tests/scenarios/$suite.json"
        if [[ -f $root/tests/config/$suite.bcfg ]]; then
            args+=(--mod-config "$root/tests/config/$suite.bcfg=peaceful-hunger.bcfg")
        fi
        # The driver considers a submitted command successful even if its
        # condition was false. Require every positive marker in the game log.
        markers=$(jq -er '.steps[].text? // empty | select(contains(" run say ph-")) | split(" run say ") | last' "$scenario")
        shots=$(jq -er '.steps[] | select(.type=="screenshot").save' "$scenario")
        for pattern in "${forbid[@]}"; do args+=(--forbid-log "$pattern"); done
        while read -r marker; do args+=(--expect-log "[Server] $marker"); done <<< "$markers"
        while read -r shot; do args+=(--expect-shot "$shot"); done <<< "$shots"
        marrow-fleet run --kind client --render "${FLEET_RENDER:-auto}" "${args[@]}" --scenario "$scenario"
        ;;
    *)
        echo 'Choose server, configured, multiplayer, fuzz, control, survival, lethal, cadence, switch, peaceful, easy or normal.' >&2
        exit 2
        ;;
esac
