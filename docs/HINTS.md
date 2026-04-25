# Pack2TheRoot Lab — Hints

Reveal one at a time. Each hint block is collapsible so you can resist
the temptation to read them all.

---

## Path A — Permissive polkit (CTF)

<details>
<summary><b>Hint 1 — Where is the misconfiguration?</b></summary>

Look in `/etc/polkit-1/rules.d/`. One of the files overrides the default
authentication requirement for a specific PackageKit action.

Which action does it touch? `grep -r 'org.freedesktop.packagekit' /etc/polkit-1/rules.d/ /usr/share/polkit-1/actions/`

The relevant upstream action is documented in
`/usr/share/polkit-1/actions/org.freedesktop.packagekit.policy`.
</details>

---

<details>
<summary><b>Hint 2 — What primitive does that action unlock?</b></summary>

`pkcon install-local` lets you install an RPM that is **not** from a
configured repository. By default this needs admin authentication; if
the polkit rule overrides that to `YES`, the install proceeds silently.

An RPM's `%post` scriptlet runs **as root** at install time. Think about
what you can put in a `%post` scriptlet.
</details>

---

<details>
<summary><b>Hint 3 — How do I build the RPM?</b></summary>

1. Set up an rpmbuild tree: `rpmdev-setuptree`.
2. Write a minimal `.spec` file with a `%post` scriptlet that either:
   - Copies `/bin/bash` somewhere and sets the setuid bit, or
   - Writes to `/root/.ssh/authorized_keys`, or
   - Simply reads `/root/flag.txt` and copies it to `/tmp/flag.txt`.
3. Build: `rpmbuild -bb your.spec`. The output RPM lands in
   `~/rpmbuild/RPMS/<arch>/`.
4. Install with `pkcon install-local --allow-untrusted <path-to.rpm>`.

Remember: `pkcon` will only skip the auth prompt if the polkit rule
genuinely allows the action. Verify by reading the rule.
</details>

---

<details>
<summary><b>Hint 4 — My rpmbuild fails / my script doesn't run</b></summary>

- If `rpmbuild` complains about missing macros, run
  `rpmdev-setuptree` first and make sure
  `~/.rpmmacros` has a `%_topdir` pointing to `~/rpmbuild`.
- Make sure your SPEC file declares `BuildArch: noarch` if you aren't
  actually building a binary. This lets it install on any arch and
  keeps the spec tiny.
- Your `%post` runs during install. Anything you write to `/tmp`
  belongs to root until you `chown` it.
- To read the flag file from your `%post`, just copy it out:
  `cp /root/flag.txt /tmp/flag.txt && chmod 644 /tmp/flag.txt`.
</details>

---

## Path B — TOCTOU exploit (actual CVE root cause)

<details>
<summary><b>Hint 5 — What are the three bugs?</b></summary>

The exploit chains three bugs in `pk-transaction.c`:

1. `InstallFiles()` overwrites `cached_transaction_flags` and
   `cached_full_paths` **unconditionally** — no check on the current
   transaction state.
2. `pk_transaction_set_state()` **silently drops** backward state
   transitions instead of aborting.
3. `pk_transaction_run()` reads `cached_transaction_flags` at
   **dispatch time**, not at the moment polkit authorised the action.

The `SIMULATE` flag (0x4) bypasses polkit entirely.
</details>

---

<details>
<summary><b>Hint 6 — Why does the race always win?</b></summary>

It's not actually a timing race. Both D-Bus messages are sent as
fire-and-forget async calls and flushed to the kernel socket buffer
together. GLib's main-loop guarantees:

- D-Bus message dispatch: **priority 0** (high)
- `g_idle_add` callback: **priority 200** (low)

So both `InstallFiles()` calls are processed before the idle callback
fires `pk_transaction_run()`. The exploit is **deterministic**.
</details>

---

<details>
<summary><b>Hint 7 — How does the exploit work step by step?</b></summary>

1. `CreateTransaction()` — get a fresh transaction object (state=NEW).
2. `InstallFiles(SIMULATE=0x4, dummy.deb)` — SIMULATE bypasses polkit.
   State transitions to READY. `g_idle_add()` queues the dispatch.
3. `InstallFiles(NONE=0x0, payload.deb)` — BUG 1 overwrites
   `cached_transaction_flags` to NONE and `cached_full_paths` to
   payload.deb. BUG 2: the state transition back to
   WAITING_FOR_AUTH is silently rejected. State stays READY.
4. GLib idle fires — BUG 3: `pk_transaction_run()` reads the
   **poisoned** cached values. Runs a real install of payload.deb
   as root. The `postinst` scriptlet creates a SUID bash.
5. Attacker runs `/tmp/.suid_bash -p` — **euid=0**.

See `docs/diagrams/04-dbus-race-sequence.svg` for the visual sequence.
</details>
