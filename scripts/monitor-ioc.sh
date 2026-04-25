#!/usr/bin/env bash
# Pack2TheRoot lab — IOC monitor.
#
# Tails the PackageKit log stream for the known assertion-failure signature
# associated with CVE-2026-41651 exploitation attempts.
#
# Signatures from the Telekom advisory:
#   * pk_transaction_finished_emit
#   * emitted_finished
#   * pk-transaction.c:514

set -u

PATTERN='pk_transaction_finished_emit|emitted_finished|pk-transaction\.c:514'

printf 'Monitoring for Pack2TheRoot IOC (CVE-2026-41651)...\n'
printf 'Pattern: %s\n\n' "${PATTERN}"

# Prefer journalctl when available (systemd), fall back to packagekit's own
# log + our entrypoint's stderr.
if command -v journalctl >/dev/null 2>&1 && journalctl --help >/dev/null 2>&1; then
    # Follow packagekit unit; -k also catches kernel messages just in case.
    exec journalctl --no-pager -f -u packagekit 2>/dev/null | \
        grep --line-buffered -iE "${PATTERN}|$" | \
        awk -v pat="${PATTERN}" '
            BEGIN { IGNORECASE = 1 }
            {
                if ($0 ~ pat) {
                    printf "\033[1;31m[IOC HIT] %s\033[0m\n", $0
                } else {
                    printf "          %s\n", $0
                }
            }
        '
else
    # Non-systemd fallback: tail the container's stderr-accessible logs.
    LOG=/var/log/packagekit.log
    [[ -f "$LOG" ]] || LOG=/dev/null
    printf '[lab] journalctl unavailable, tailing %s\n' "$LOG"
    tail -F "$LOG" | awk -v pat="${PATTERN}" '
        BEGIN { IGNORECASE = 1 }
        {
            if ($0 ~ pat) {
                printf "\033[1;31m[IOC HIT] %s\033[0m\n", $0
            } else {
                printf "          %s\n", $0
            }
        }
    '
fi
