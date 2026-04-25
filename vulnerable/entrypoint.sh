#!/usr/bin/env bash
# Pack2TheRoot lab — vulnerable container entrypoint (CTF mode).
#
# Starts the full stack: dbus + polkitd + packagekitd + sshd, then blocks
# on dbus so the container stays alive. Players connect via:
#   ssh labuser@localhost -p 2222   (password: labuser)

set -euo pipefail

log() { printf '[lab] %s\n' "$*" >&2; }

# ---------------------------------------------------------------------------
# 1. system bus
# ---------------------------------------------------------------------------
mkdir -p /run/dbus
if ! pgrep -x dbus-daemon >/dev/null 2>&1; then
    log "starting system dbus-daemon"
    dbus-daemon --system --nofork --nopidfile --nosyslog &
    for _ in $(seq 1 20); do
        [[ -S /run/dbus/system_bus_socket ]] && break
        sleep 0.2
    done
fi

# ---------------------------------------------------------------------------
# 2. polkit (D-Bus-activated; pre-start it so the rule file is picked up)
# ---------------------------------------------------------------------------
POLKITD_BIN=$(command -v polkitd 2>/dev/null || true)
if [[ -z "${POLKITD_BIN}" ]]; then
    for c in /usr/lib/polkit-1/polkitd /usr/libexec/polkitd; do
        [[ -x "$c" ]] && POLKITD_BIN="$c" && break
    done
fi
if [[ -n "${POLKITD_BIN}" ]]; then
    if ! pgrep -f polkitd >/dev/null 2>&1; then
        log "starting polkitd (${POLKITD_BIN})"
        "${POLKITD_BIN}" --no-debug &
        sleep 0.5
    fi
fi

# ---------------------------------------------------------------------------
# 3. PackageKit daemon
# ---------------------------------------------------------------------------
if ! pgrep -x packagekitd >/dev/null 2>&1; then
    log "starting packagekitd"
    /usr/libexec/packagekitd --disable-timer &
    sleep 1
fi

# ---------------------------------------------------------------------------
# 4. sshd (for player access)
# ---------------------------------------------------------------------------
if ! pgrep -x sshd >/dev/null 2>&1; then
    log "starting sshd on :22"
    /usr/sbin/sshd -D -e &
    sleep 0.3
fi

log ""
log "Pack2TheRoot lab — VULNERABLE target ready."
log "  ssh labuser@localhost -p 2222      (password: labuser)"
log "  flag location: /root/flag.txt (400 root:root)"
log "  challenge: docs/CHALLENGE.md"
log ""
log "PackageKit version: $(pkcon --version 2>/dev/null || echo 'unknown')"

DBUS_PID=$(pgrep -x dbus-daemon | head -n1)
if [[ -n "${DBUS_PID}" ]]; then
    # shellcheck disable=SC2064
    trap "kill ${DBUS_PID} 2>/dev/null || true" TERM INT
    tail --pid="${DBUS_PID}" -f /dev/null
else
    tail -f /dev/null
fi
