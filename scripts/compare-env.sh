#!/usr/bin/env bash
# Pack2TheRoot lab — side-by-side comparison of vulnerable vs patched.
#
# Run this from the lab root on the host. It shells into both containers,
# runs check-version.sh and check-preconditions.sh, and prints the results
# next to each other so a defender can see exactly what the fix changes.

set -u

VULN=pack2theroot-vuln
PATCH=pack2theroot-patched

if ! command -v docker >/dev/null 2>&1; then
    echo "docker not found on PATH" >&2; exit 2
fi

run_in() {
    local container="$1" script="$2"
    docker exec -u labuser "${container}" "/opt/lab/${script}" 2>&1 || true
}

section() {
    printf '\n========== %s ==========\n' "$*"
}

for c in "${VULN}" "${PATCH}"; do
    if ! docker inspect "$c" >/dev/null 2>&1; then
        echo "container ${c} is not running — start the lab first:" >&2
        echo "    docker compose up -d" >&2
        exit 2
    fi
done

section "check-version.sh"
printf -- "-- VULNERABLE (%s) --\n" "${VULN}"
run_in "${VULN}" check-version.sh
printf -- "\n-- PATCHED (%s) --\n" "${PATCH}"
run_in "${PATCH}" check-version.sh

section "check-preconditions.sh"
printf -- "-- VULNERABLE (%s) --\n" "${VULN}"
run_in "${VULN}" check-preconditions.sh
printf -- "\n-- PATCHED (%s) --\n" "${PATCH}"
run_in "${PATCH}" check-preconditions.sh

printf '\nDone.\n'
