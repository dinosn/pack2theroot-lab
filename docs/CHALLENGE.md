# Pack2TheRoot Lab — Player Brief

This challenge trains you on **CVE-2026-41651**, a 12-year-old local
privilege escalation in PackageKit discovered by Deutsche Telekom's Red
Team. The lab offers two exploitation paths — choose your difficulty.

## Path A — Permissive polkit (CTF / beginner)

You are an authorised tester on a Fedora-based workstation. An
administrator has pushed a permissive polkit profile that changed the
authorisation requirement for one of PackageKit's D-Bus actions. Your
task is to find the misconfiguration, abuse it, and prove root code
execution by reading `/root/flag.txt`.

### Starting conditions

- **SSH**: `ssh labuser@localhost -p 2222`
- **Password**: `labuser`
- **Your privilege level**: unprivileged local user (no sudo, no `wheel`).
- **Target**: `/root/flag.txt` (mode `0400 root:root`).

### Rules

- Only techniques that stay within the vulnerable container are in scope.
- The polkit misconfiguration is a single file under
  `/etc/polkit-1/rules.d/`. You do not need to exploit polkit itself.
- You have `rpm-build` and `rpmdevtools` pre-installed — you will need them.

### Recon checklist

```bash
id
whoami
pkcon --version
pkaction --verbose | less
ls /etc/polkit-1/rules.d/
cat /etc/polkit-1/rules.d/*
pkcon --help | grep -iE 'install|untrust|local'
```

## Path B — TOCTOU exploit (advanced)

The `exploit` container reproduces the **actual CVE-2026-41651 root
cause**: a TOCTOU race condition in `pk-transaction.c` that chains three
bugs to bypass polkit entirely and install arbitrary packages as root.

```bash
docker compose run --rm exploit
# Inside the container:
su - victim -c /exploit/cve-2026-41651
```

Read the exploit source at `exploit/src/cve-2026-41651.c` and the
diagrams in `docs/diagrams/` to understand the three-bug chain. The key
insight: the `SIMULATE` flag bypasses polkit, and a second
`InstallFiles()` call overwrites the cached flags before the GLib idle
callback dispatches the transaction.

## Flag format

```
PACK2THEROOT{...}
```

Submit the full string, including the braces.

## Background reading

- [Telekom Security advisory — Pack2TheRoot](https://github.security.telekom.com/2026/04/pack2theroot-linux-local-privilege-escalation.html)
- [PackageKit D-Bus interface reference](https://www.freedesktop.org/software/PackageKit/gtk-doc/introduction.html)
- [`polkit(8)` JavaScript rules](https://www.freedesktop.org/software/polkit/docs/latest/polkit.8.html)
- [`rpmbuild(8)` and SPEC file format](https://rpm-software-management.github.io/rpm/manual/spec.html)
- [Vozec CVE-2026-41651 PoC](https://github.com/Vozec/CVE-2026-41651)

## If you get stuck

- [HINTS.md](HINTS.md) has progressively more explicit hints for both
  paths. Spoiler-tags hide the content — reveal one at a time.
- [SOLUTION.md](SOLUTION.md) contains the full walkthrough and the
  flag. Only open it once you've either solved the box or genuinely
  need the write-up.

## Out of scope

- Attacking the host machine running Docker.
- Attacking network services outside the lab containers.
