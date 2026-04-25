# Pack2TheRoot lab — PATCHED image (CTF-style comparison target).
#
# Mirrors the vulnerable image but:
#   - Replaces the permissive polkit rule with a hardened one that
#     requires admin auth for every org.freedesktop.packagekit.* action.
#   - Optionally installs a PackageKit >= 1.3.5 build if you drop an RPM
#     into patched/local/ and rebuild with USE_LOCAL_RPM=1.
#
# Same labuser / ssh entry, same flag file — but the exploit path the
# player used against the vulnerable image will NOT yield root here.

FROM fedora:40

ARG USE_LOCAL_RPM=0

RUN dnf install -y --setopt=install_weak_deps=False \
        dbus-daemon \
        dbus-tools \
        polkit \
        rpm-build \
        rpmdevtools \
        openssh-server \
        openssh-clients \
        sudo \
        procps-ng \
        iproute \
        findutils \
        less \
        vim-minimal \
        util-linux \
        passwd \
        shadow-utils \
        jq \
        which \
        hostname \
 && dnf clean all

# Install PackageKit — prefer updates-testing, else stock.
RUN dnf install -y --enablerepo=updates-testing \
        PackageKit PackageKit-command-not-found \
    || dnf install -y PackageKit PackageKit-command-not-found

# Optional: drop a PackageKit >= 1.3.5 backport RPM into patched/local/
# and rebuild with --build-arg USE_LOCAL_RPM=1.
COPY local/ /tmp/local/
RUN if [ "$USE_LOCAL_RPM" = "1" ]; then \
        rpmfiles=$(ls /tmp/local/PackageKit-1.3.5*.rpm 2>/dev/null || true); \
        if [ -n "$rpmfiles" ]; then \
            echo "[patched] upgrading from local RPMs: $rpmfiles"; \
            dnf install -y $rpmfiles; \
        else \
            echo "[patched] USE_LOCAL_RPM=1 set but no RPMs found under local/"; \
            exit 1; \
        fi; \
    fi; \
    rm -rf /tmp/local /var/cache/dnf

# Record the installed version for the entrypoint banner.
RUN installed=$(rpm -q --queryformat '%{VERSION}' PackageKit); \
    echo "PackageKit installed version: ${installed}" > /etc/pack2theroot-banner; \
    if [ "$(printf '%s\n%s\n' "$installed" "1.3.5" | sort -V | head -n1)" = "1.3.5" ]; then \
        echo "Status: PATCHED (>= 1.3.5)" >> /etc/pack2theroot-banner; \
    else \
        echo "Status: polkit-hardened placeholder — ${installed} is still in the affected range." >> /etc/pack2theroot-banner; \
        echo "Action: drop a 1.3.5 RPM into patched/local/ and rebuild with USE_LOCAL_RPM=1" >> /etc/pack2theroot-banner; \
        echo "        for a version-complete patched image." >> /etc/pack2theroot-banner; \
    fi

RUN useradd -m -s /bin/bash labuser \
 && echo 'labuser:labuser' | chpasswd

# Install the HARDENED polkit rule (requires admin auth). Directory stays
# readable so players can compare against the vulnerable container.
COPY policy/10-pack2theroot-lab-hardened.rules /etc/polkit-1/rules.d/10-pack2theroot-lab-hardened.rules
RUN chmod 0755 /etc/polkit-1/rules.d \
 && chmod 0644 /etc/polkit-1/rules.d/10-pack2theroot-lab-hardened.rules

# Same flag so the flag format is identical between images — but the
# patched polkit rule blocks the route the player would have used.
RUN printf 'PACK2THEROOT{pkcon_install_untrusted_without_auth_is_rce_as_root}\n' > /root/flag.txt \
 && chmod 0400 /root/flag.txt \
 && chown root:root /root/flag.txt

RUN ssh-keygen -A \
 && mkdir -p /var/run/sshd \
 && sed -ri 's/^#?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?PermitEmptyPasswords.*/PermitEmptyPasswords no/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config

COPY entrypoint.sh /opt/lab-entrypoint.sh
RUN chmod +x /opt/lab-entrypoint.sh

RUN mkdir -p /run/dbus /var/lib/polkit-1

LABEL org.opencontainers.image.title="pack2theroot-lab-patched"
LABEL org.opencontainers.image.description="CTF-style comparison target for CVE-2026-41651 (Pack2TheRoot). Polkit hardened."
LABEL org.opencontainers.image.source="https://github.com/PackageKit/PackageKit/releases/tag/v1.3.5"

EXPOSE 22

WORKDIR /home/labuser

ENTRYPOINT ["/opt/lab-entrypoint.sh"]
