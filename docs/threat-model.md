# Threat model for the Pack2TheRoot lab

## Attacker

- Has a **local, interactive shell** on the target system as an
  unprivileged user (e.g., `labuser`).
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
| Fixed version (≥ 1.3.5) | `patched/Dockerfile` upgrades via `updates-testing` or builds from upstream tarball |
| Unprivileged attacker stance | `labuser` account with no sudo / wheel membership |
| PackageKit running under polkit on the system bus | `entrypoint.sh` starts `dbus-daemon`, `polkitd`, `packagekitd` |
| Detection workflow | `scripts/monitor-ioc.sh` tails the journal for `pk_transaction_finished_emit` / `pk-transaction.c:514` |
| Verification workflow | `scripts/check-version.sh` + `scripts/check-preconditions.sh` + `scripts/compare-env.sh` |

## What this lab does *not* model

- **The exploit itself.** Telekom has withheld the PoC to let patches land.
  Publishing a working primitive would invert the benefit.
- **Real-world desktop graphical session nuances.** Polkit's "active
  session" tracking (from `logind`) behaves slightly differently inside a
  container than on bare metal; the pre-condition checks account for that.
- **Cockpit's remote-management surface.** The advisory notes that Cockpit
  expands exposure; reproducing that cleanly requires an extra service
  container and is out of scope for v1.

## Why no `--privileged`

The lab deliberately uses `cap_add: SYS_ADMIN` instead of `--privileged`
so that:

- The container cannot trivially escape to the host kernel.
- The same image can be used on hardened Docker hosts without broad
  capability grants.
- Defenders reading this repo can copy the pattern without inheriting a
  full-root container.

If your reproduction of the full exploit (post-disclosure) genuinely
requires additional capabilities, document exactly which ones and why in
your fork's commit message.

## Ethics & responsible use

- This lab is for **authorised** defensive research, classroom work, and
  patch-validation.
- Do not deploy either image on a multi-tenant host.
- Do not push a weaponised fork while patches are still rolling out.
- If you find a related issue, report it upstream before publishing.
