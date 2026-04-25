#!/usr/bin/env bash
# Pack2TheRoot lab — patched container entrypoint (CTF mode).

set -euo pipefail

log() { printf '[lab] %s\n' "$*" >&2; }

mkdir -p /run/dbus
if ! pgrep -x dbus-daemon >/dev/null 2>&1; then
    log "starting system dbus-daemon"
    dbus-daemon --system --nofork --nopidfile --nosyslog &
    for _ in $(seq 1 20); do
        [[ -S /run/dbus/system_bus_socket ]] && break
        sleep 0.2
    done
fi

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

if ! pgrep -x packagekitd >/dev/null 2>&1; then
    log "starting packagekitd"
    /usr/libexec/packagekitd --disable-timer &
    sleep 1
fi

if ! pgrep -x sshd >/dev/null 2>&1; then
    log "starting sshd on :22"
    /usr/sbin/sshd -D -e &
    sleep 0.3
fi

log ""
log "Pack2TheRoot lab — PATCHED target ready."
log "  ssh labuser@localhost -p 2223      (password: labuser)"
if [[ -r /etc/pack2theroot-banner ]]; then
    while IFS= read -r line; do log "$line"; done < /etc/pack2theroot-banner
fi

DBUS_PID=$(pgrep -x dbus-daemon | head -n1)
if [[ -n "${DBUS_PID}" ]]; then
    # shellcheck disable=SC2064
    trap "kill ${DBUS_PID} 2>/dev/null || true" TERM INT
    tail --pid="${DBUS_PID}" -f /dev/null
else
    tail -f /dev/null
fi
