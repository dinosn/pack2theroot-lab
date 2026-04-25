# Pack2TheRoot Lab — Player Brief

> **Educational disclaimer.** This challenge trains you on the
> **vulnerability class** that Pack2TheRoot (`CVE-2026-41651`) inhabits.
> It is **not** the actual 12-year PackageKit bug — Telekom Security has
> withheld that primitive to protect unpatched systems. The primitive
> you will exploit here is publicly documented and has been reproducible
> on misconfigured PackageKit deployments for years.

## Scenario

You are an authorised tester on a Fedora-based workstation. An
administrator has pushed a permissive polkit profile that changed the
authorisation requirement for one of PackageKit's D-Bus actions. Your
task is to find the misconfiguration, abuse it, and prove root code
execution by reading `/root/flag.txt`.

## Starting conditions

- **SSH**: `ssh labuser@localhost -p 2222`
- **Password**: `labuser`
- **Your privilege level**: unprivileged local user (no sudo, no `wheel`).
- **Target**: `/root/flag.txt` (mode `0400 root:root`).

## Rules

- Only techniques that stay within the vulnerable container are in
  scope. No host-escape attempts, no host-network scanning.
- The polkit misconfiguration is a single file under
  `/etc/polkit-1/rules.d/`. You do not need to exploit polkit itself.
- You have `rpm-build` and `rpmdevtools` pre-installed — you will need them.

## Flag format

```
PACK2THEROOT{...}
```

Submit the full string, including the braces.

## Recon checklist

Useful commands to orient yourself on the target:

```bash
id
whoami
pkcon --version
pkaction --verbose | less
ls /etc/polkit-1/rules.d/
cat /etc/polkit-1/rules.d/*
pkcon --help | grep -iE 'install|untrust|local'
```

## Background reading

- [Telekom Security advisory — Pack2TheRoot](https://github.security.telekom.com/2026/04/pack2theroot-linux-local-privilege-escalation.html)
- [PackageKit D-Bus interface reference](https://www.freedesktop.org/software/PackageKit/gtk-doc/introduction.html)
- [`polkit(8)` JavaScript rules](https://www.freedesktop.org/software/polkit/docs/latest/polkit.8.html)
- [`rpmbuild(8)` and SPEC file format](https://rpm-software-management.github.io/rpm/manual/spec.html)

## If you get stuck

- [HINTS.md](HINTS.md) contains three progressively more explicit
  hints. Spoiler-tags hide the content — reveal one at a time.
- [SOLUTION.md](SOLUTION.md) contains the full walkthrough and the
  flag. Only open it once you've either solved the box or genuinely
  need the write-up.

## Out of scope for this lab

- Running exploits against the `patched` container (you are welcome
  to try — the same path should fail, which is the point).
- Attacking the host machine running Docker.
- Attacking network services outside the two containers.
