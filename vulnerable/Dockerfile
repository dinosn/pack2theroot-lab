# Pack2TheRoot lab — VULNERABLE image (CTF-style challenge target).
#
# Reproduces a PackageKit-family privilege escalation primitive:
#   - PackageKit 1.2.x (within the CVE-2026-41651 affected range)
#   - A permissive polkit rule that allows `package-install-untrusted`
#     without authentication
#   - SSH access for an unprivileged `labuser` account
#   - A flag at /root/flag.txt readable only as root
#
# This is NOT the Pack2TheRoot 12-year bug itself (that primitive is
# embargoed). It is a publicly documented vulnerability-class primitive
# that trains the same defensive and offensive reflexes.

FROM fedora:40

ARG DEBIAN_FRONTEND=noninteractive

RUN dnf install -y --setopt=install_weak_deps=False \
        dbus-daemon \
        dbus-tools \
        polkit \
        PackageKit \
        PackageKit-command-not-found \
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
 && dnf clean all \
 && rm -rf /var/cache/dnf

# Unprivileged player account. Password: labuser (documented in README).
RUN useradd -m -s /bin/bash labuser \
 && echo 'labuser:labuser' | chpasswd

# Install the deliberately-permissive polkit rule that IS the challenge.
# Open the rules directory so players can enumerate it (this matches the
# default posture on many Debian/Ubuntu installs and makes the challenge
# solvable without root-level recon).
COPY policy/10-pack2theroot-lab-misconfig.rules /etc/polkit-1/rules.d/10-pack2theroot-lab-misconfig.rules
RUN chmod 0755 /etc/polkit-1/rules.d \
 && chmod 0644 /etc/polkit-1/rules.d/10-pack2theroot-lab-misconfig.rules

# Flag the player needs to read as root.
RUN printf 'PACK2THEROOT{pkcon_install_untrusted_without_auth_is_rce_as_root}\n' > /root/flag.txt \
 && chmod 0400 /root/flag.txt \
 && chown root:root /root/flag.txt

# SSH server — keygen + relax to allow password login for labuser.
RUN ssh-keygen -A \
 && mkdir -p /var/run/sshd \
 && sed -ri 's/^#?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?PermitEmptyPasswords.*/PermitEmptyPasswords no/' /etc/ssh/sshd_config \
 && sed -ri 's/^#?UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config

# Lab helper scripts are mounted read-only at /opt/lab.
COPY entrypoint.sh /opt/lab-entrypoint.sh
RUN chmod +x /opt/lab-entrypoint.sh

RUN mkdir -p /run/dbus /var/lib/polkit-1

LABEL org.opencontainers.image.title="pack2theroot-lab-vulnerable"
LABEL org.opencontainers.image.description="CTF target for CVE-2026-41651 (Pack2TheRoot). Vulnerable — permissive polkit rule + PackageKit <= 1.3.4."
LABEL org.opencontainers.image.source="https://github.security.telekom.com/2026/04/pack2theroot-linux-local-privilege-escalation.html"

EXPOSE 22

WORKDIR /home/labuser

ENTRYPOINT ["/opt/lab-entrypoint.sh"]
