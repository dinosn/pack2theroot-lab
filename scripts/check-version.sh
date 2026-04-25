#!/usr/bin/env bash
# Pack2TheRoot lab — PackageKit version check.
#
# Prints the PackageKit client + daemon version and declares VULNERABLE or
# PATCHED against the CVE-2026-41651 affected range (>= 1.0.2, <= 1.3.4).

set -u

RED=$'\033[1;31m'
GREEN=$'\033[1;32m'
YELLOW=$'\033[1;33m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

# Affected range from the Telekom advisory.
MIN_BAD="1.0.2"
MAX_BAD="1.3.4"
FIXED="1.3.5"

semver_le() {
    # semver_le A B  ->  true if A <= B
    [[ "$1" == "$2" ]] && return 0
    local first
    first=$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n1)
    [[ "$first" == "$1" ]]
}

host_name() {
    if command -v hostname >/dev/null 2>&1; then hostname
    elif [[ -r /etc/hostname ]]; then cat /etc/hostname
    else uname -n
    fi
}

printf "%sPack2TheRoot (CVE-2026-41651) — version check%s\n" "${BOLD}" "${RESET}"
printf '  hostname: %s\n' "$(host_name)"

# ------------------- pkcon client version -------------------
if command -v pkcon >/dev/null 2>&1; then
    CLIENT=$(pkcon --version 2>/dev/null | awk '{print $NF; exit}')
else
    CLIENT=""
fi

# ------------------- daemon version (best-effort) -------------------
#
# gdbus Get returns values shaped like "(<uint32 1>,)"; we only want the
# numeric tail.
dbus_prop() {
    local prop="$1"
    gdbus call --system \
        --dest org.freedesktop.PackageKit \
        --object-path /org/freedesktop/PackageKit \
        --method org.freedesktop.DBus.Properties.Get \
        org.freedesktop.PackageKit "$prop" 2>/dev/null \
        | grep -oE '[0-9]+' | tail -n1
}

DAEMON=""
if command -v gdbus >/dev/null 2>&1; then
    MAJOR=$(dbus_prop VersionMajor || true)
    MINOR=$(dbus_prop VersionMinor || true)
    MICRO=$(dbus_prop VersionMicro || true)
    if [[ -n "${MAJOR}" ]]; then
        DAEMON="${MAJOR}.${MINOR:-0}.${MICRO:-0}"
    fi
fi

# ------------------- RPM / DEB package version fallback -------------------
PKG=""
if command -v rpm >/dev/null 2>&1; then
    PKG=$(rpm -q --queryformat '%{VERSION}' PackageKit 2>/dev/null || true)
fi
if [[ -z "${PKG}" ]] && command -v dpkg-query >/dev/null 2>&1; then
    PKG=$(dpkg-query -W -f='${Version}' packagekit 2>/dev/null | awk -F'[-+~]' '{print $1}' || true)
fi

printf '  pkcon client:    %s\n' "${CLIENT:-<not found>}"
printf '  daemon (D-Bus):  %s\n' "${DAEMON:-<unreachable>}"
printf '  package version: %s\n' "${PKG:-<not installed>}"

# Pick the most authoritative version we have. Package manager metadata is
# the ground truth for "which PackageKit is on disk"; D-Bus / pkcon client
# are confirmation that the running daemon matches. Order: PKG, DAEMON,
# CLIENT.
VERSION=""
for candidate in "${PKG}" "${DAEMON}" "${CLIENT}"; do
    if [[ -n "${candidate}" ]]; then VERSION="${candidate}"; break; fi
done

if [[ -z "${VERSION}" ]]; then
    printf '  %sStatus:%s UNKNOWN — could not determine PackageKit version\n' "${YELLOW}" "${RESET}"
    exit 2
fi

if semver_le "${MIN_BAD}" "${VERSION}" && semver_le "${VERSION}" "${MAX_BAD}"; then
    printf '  %sStatus: VULNERABLE%s — %s is in the affected range [%s .. %s]\n' \
        "${RED}" "${RESET}" "${VERSION}" "${MIN_BAD}" "${MAX_BAD}"
    printf '  Fix: upgrade to PackageKit %s or apply your distro backport.\n' "${FIXED}"
    printf '  Advisory: https://github.security.telekom.com/2026/04/pack2theroot-linux-local-privilege-escalation.html\n'
    exit 1
elif semver_le "${FIXED}" "${VERSION}"; then
    printf '  %sStatus: PATCHED%s — %s >= %s\n' "${GREEN}" "${RESET}" "${VERSION}" "${FIXED}"
    exit 0
else
    printf '  %sStatus: out of advertised range%s — %s < %s\n' "${YELLOW}" "${RESET}" "${VERSION}" "${MIN_BAD}"
    printf '  Manually review, the advisory only confirms %s..%s.\n' "${MIN_BAD}" "${MAX_BAD}"
    exit 0
fi
