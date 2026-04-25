# References

## Primary sources

- **Telekom Security advisory — Pack2TheRoot: Cross-Distro Local Privilege
  Escalation Vulnerability (22 Apr 2026)**
  <https://github.security.telekom.com/2026/04/pack2theroot-linux-local-privilege-escalation.html>
  Original disclosure. Confirms:
  - CVE-2026-41651
  - Affected range: PackageKit `1.0.2` — `1.3.4`
  - Fixed in `1.3.5`
  - CVSS 3.1: 8.8 (HIGH)
  - Discovery: Deutsche Telekom Security GmbH Red Team, assisted by
    Claude Opus (Anthropic)

- **Upstream fix — PackageKit 1.3.5 release**
  <https://github.com/PackageKit/PackageKit/releases/tag/v1.3.5>

- **Fix commit — `76cfb675`**
  <https://github.com/PackageKit/PackageKit/commit/76cfb675fb31acc3ad5595d4380bfff56d2a8697>

- **NVD — CVE-2026-41651**
  <https://nvd.nist.gov/vuln/detail/CVE-2026-41651>

- **GitHub Security Advisory — GHSA-f55j-vvr9-69xv**
  <https://github.com/PackageKit/PackageKit/security/advisories/GHSA-f55j-vvr9-69xv>

## Public PoC

- **Vozec/CVE-2026-41651** — C exploit with Dockerfile
  <https://github.com/Vozec/CVE-2026-41651>

## Distribution trackers

- Debian Security Tracker — `CVE-2026-41651`
  <https://security-tracker.debian.org/tracker/CVE-2026-41651>
- Ubuntu CVE — `CVE-2026-41651`
  <https://ubuntu.com/security/CVE-2026-41651>
- Red Hat — `CVE-2026-41651`
  <https://access.redhat.com/security/cve/CVE-2026-41651>
- Fedora — updates via Koji (search for `PackageKit-1.3.5`)
  <https://koji.fedoraproject.org/>
- Amazon Linux — ALAS
  <https://explore.alas.aws.amazon.com/CVE-2026-41651.html>

## Secondary coverage

- SecurityAffairs —
  <https://securityaffairs.com/191231/security/12-year-old-pack2theroot-bug-lets-linux-users-gain-root-privileges.html>
- BleepingComputer —
  <https://www.bleepingcomputer.com/news/security/new-pack2theroot-flaw-gives-hackers-root-linux-access/>
- CybersecurityNews —
  <https://cybersecuritynews.com/pack2theroot-vulnerability/>
- Cryptika —
  <https://www.cryptika.com/critical-pack2theroot-vulnerability-let-attackers-gain-root-access-or-compromise-the-system/>
- Anavem —
  <https://www.anavem.com/en/news/cybersecurity/pack2theroot-linux-flaw-grants-root-access-via-packagekit>
- CyberKendra —
  <https://www.cyberkendra.com/2026/04/pack2theroot-flaw-lets-root-to-any.html>
- RankIteo —
  <https://blog.rankiteo.com/debubufed1776933436-debian-fedora-ubuntu-vulnerability-april-2026/>
- CVEReports technical analysis —
  <https://cvereports.com/reports/CVE-2026-41651>

## PackageKit background reading

- PackageKit project page — <https://www.freedesktop.org/software/PackageKit/>
- PackageKit source — <https://github.com/PackageKit/PackageKit>
- D-Bus interface reference —
  <https://www.freedesktop.org/software/PackageKit/gtk-doc/introduction.html>
- polkit — <https://gitlab.freedesktop.org/polkit/polkit>
