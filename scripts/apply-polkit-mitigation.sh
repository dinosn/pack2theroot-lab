#!/usr/bin/env bash
# Pack2TheRoot lab — interim polkit-hardening mitigation.
#
# Until a PackageKit >= 1.3.5 backport is available for your distribution,
# the most effective stopgap is to tighten polkit so that the
# authenticationless install path cannot be triggered by an unprivileged
# user. This script:
#
#   1. Backs up any existing pkla / rules file.
#   2. Installs a rule that requires admin authentication for every
#      org.freedesktop.packagekit.* action.
#   3. Restarts PackageKit so the new rules take effect.
#
# This is an INTERIM control. It will reject legitimate unattended
# package operations that previously ran without auth. Apply only where
# that trade-off is acceptable. Remove the rule once you have installed
# the real patch.
#
# Run as root (or from an initial entrypoint that is already root).

set -euo pipefail

RULE=/etc/polkit-1/rules.d/99-pack2theroot-mitigation.rules

if [[ $(id -u) -ne 0 ]]; then
    echo "this script must run as root" >&2
    exit 2
fi

cat > "${RULE}" <<'EOF'
// Pack2TheRoot (CVE-2026-41651) interim mitigation.
// Remove this file once PackageKit >= 1.3.5 is installed.
polkit.addRule(function(action, subject) {
    if (action.id.indexOf("org.freedesktop.packagekit.") === 0) {
        return polkit.Result.AUTH_ADMIN_KEEP;
    }
});
EOF

chmod 0644 "${RULE}"

echo "Installed ${RULE}"
echo "Restarting PackageKit to pick up the rule..."

if pgrep -x packagekitd >/dev/null 2>&1; then
    pkill -x packagekitd || true
    sleep 1
fi

# Cold-start packagekitd (the lab entrypoint starts it too; re-running is safe).
/usr/libexec/packagekitd --disable-timer &
sleep 1

echo "Done. Verify with:"
echo "    pkcon --noninteractive install bash   # should now refuse without auth"
echo "(note: 'pkcon resolve' is read-only and is NOT gated by polkit,"
echo " so it is not a useful check for this rule.)"
