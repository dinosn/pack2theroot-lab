# Threat model for the Pack2TheRoot lab

## Attacker

- Has a **local, interactive shell** on the target system as an
  unprivileged user (e.g., `labuser` / `victim`).
- Is **not** a member of `wheel`, `sudo`, `admin`, or any PolicyKit-trusted
  administrator group.
- Does not need an active graphical session; the advisory confirms
  exploitation on Ubuntu Server too.
- May or may not have network access to external repositories — the
  advisory does not require a network path for the core primitive.

## Defender

- Runs a distribution that ships PackageKit by default (Ubuntu, Debian,
  Fedora, Rocky, RHEL with Cockpit).
- Relies on polkit to gate administrative package operations.
- Wants to answer three operational questions:
  1. Is my system in the affected version range?
  2. Can I detect exploitation attempts in the journal?
  3. Did the backport actually reach the running daemon?

## What this lab models

| Concern | Modelled by |
|---|---|
| Affected version (≤ 1.3.4) | `vulnerable/Dockerfile` pulls the stock Fedora 40 `PackageKit` package |
| TOCTOU root cause | `exploit/Dockerfile` builds PackageKit 1.3.4 from source (commit `2149735`) |
| Fixed version (≥ 1.3.5) | `patched/Dockerfile` upgrades via `updates-testing` or local RPM |
| Unprivileged attacker stance | `labuser` / `victim` accounts with no sudo / wheel membership |
| PackageKit running under polkit on the system bus | `entrypoint.sh` starts `dbus-daemon`, `polkitd`, `packagekitd` |
| Permissive polkit misconfiguration | `vulnerable/policy/10-pack2theroot-lab-misconfig.rules` |
| TOCTOU D-Bus race exploit | `exploit/src/cve-2026-41651.c` — the public PoC |
| Detection workflow | `scripts/monitor-ioc.sh` tails the journal for `pk_transaction_finished_emit` / `pk-transaction.c:514` |
| Verification workflow | `scripts/check-version.sh` + `scripts/check-preconditions.sh` + `scripts/compare-env.sh` |
| Comprehensive check | `scripts/exploit-check.sh` — version, polkit, D-Bus, IOC checks |

## Attack primitives

### Path A — Permissive polkit (CTF)

A deliberately misconfigured polkit rule grants `polkit.Result.YES` for
`org.freedesktop.packagekit.package-install-untrusted`. This allows
`pkcon install-local --allow-untrusted` to run without authentication.
The `%post` scriptlet of a crafted RPM executes as root.

### Path B — TOCTOU race (actual CVE-2026-41651 root cause)

Three chained bugs in `pk-transaction.c`:

1. **BUG 1**: `InstallFiles()` overwrites `cached_transaction_flags` and
   `cached_full_paths` unconditionally — no state guard.
2. **BUG 2**: `pk_transaction_set_state()` silently drops backward state
   transitions — flags already poisoned.
3. **BUG 3**: `pk_transaction_run()` reads cached flags at dispatch time,
   not at authorization time.

Combined with the `SIMULATE` flag bypass (skips polkit), this allows an
unprivileged user to install arbitrary packages as root via two async
D-Bus calls. The attack is deterministic — GLib priority ordering
guarantees both messages dispatch before the idle callback.

## What this lab does *not* model

- **Cockpit's remote-management surface.** The advisory notes that Cockpit
  expands exposure; reproducing that cleanly requires an extra service
  container and is out of scope for v1.
- **Real-world desktop graphical session nuances.** Polkit's "active
  session" tracking (from `logind`) behaves slightly differently inside a
  container than on bare metal; the pre-condition checks account for that.

## Why `--privileged` for the exploit container

The exploit container requires `--privileged` to run the full
dbus/polkitd/packagekitd service stack. The CTF containers use the
narrower `cap_add: SYS_ADMIN` + `apparmor:unconfined` because they
don't need to reproduce the race condition against a self-built
PackageKit.

If your reproduction requires additional capabilities, document exactly
which ones and why in your commit message.

## Ethics & responsible use

- This lab is for **authorised** defensive research, classroom work, and
  patch-validation.
- Do not deploy either image on a multi-tenant host.
- If you find a related issue, report it upstream before publishing.
