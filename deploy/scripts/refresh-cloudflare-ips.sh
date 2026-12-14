#!/usr/bin/env python3
"""Refresh Cloudflare IPv4/IPv6 CIDR ranges (UFW + Apache mod_remoteip) and Origin Pull CA."""

import ipaddress
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request

IPV4_URL = "https://www.cloudflare.com/ips-v4"
IPV6_URL = "https://www.cloudflare.com/ips-v6"
ORIGIN_CA_URL = "https://developers.cloudflare.com/ssl/static/authenticated_origin_pull_ca.pem"
STATE_FILE = pathlib.Path("/var/lib/cloudflare-ips/cidrs.txt")
APACHE_CONF = pathlib.Path("/etc/apache2/conf-available/cloudflare-remoteip.conf")
ORIGIN_CA_PATH = pathlib.Path("/etc/ssl/certs/cloudflare-origin-pull-ca.pem")
UFW_COMMENT = "cloudflare-edge"
USER_AGENT = "erassocietypeds-cf-refresh/1.1"


def fetch_text(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=15) as resp:
        return resp.read().decode("utf-8")


def fetch_cidrs(url: str, version: int, minimum: int) -> list[str]:
    cidrs: list[str] = []
    for line in fetch_text(url).splitlines():
        s = line.strip()
        if not s:
            continue
        net = ipaddress.ip_network(s, strict=True)
        if net.version != version:
            raise ValueError(f"Expected IPv{version} CIDR from {url}, got {s!r}")
        cidrs.append(str(net))
    cidrs = sorted(set(cidrs))
    if len(cidrs) < minimum:
        raise RuntimeError(f"Refusing update: got only {len(cidrs)} IPv{version} CIDRs from {url} (min {minimum})")
    return cidrs


def run(cmd: list[str], check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, check=check, text=True, capture_output=True)


def reload_apache_or_rollback(target: pathlib.Path, backup: pathlib.Path) -> None:
    test = run(["apache2ctl", "configtest"], check=False)
    if test.returncode != 0:
        if backup.exists():
            shutil.copy2(backup, target)
        raise RuntimeError(f"apache2ctl configtest failed: {test.stderr or test.stdout}")
    backup.unlink(missing_ok=True)
    run(["systemctl", "reload", "apache2"])


def update_apache_remoteip(v4: list[str], v6: list[str]) -> None:
    lines = ["# Restore real visitor IPs behind Cloudflare proxy (managed by refresh-cloudflare-ips.sh)"]
    lines.append("RemoteIPHeader CF-Connecting-IP")
    for cidr in v4 + v6:
        lines.append(f"RemoteIPTrustedProxy {cidr}")
    lines.append("LogFormat \"%a %l %u %t \\\"%r\\\" %>s %O \\\"%{Referer}i\\\" \\\"%{User-Agent}i\\\"\" combined")
    content = "\n".join(lines) + "\n"

    backup = APACHE_CONF.with_suffix(".conf.bak")
    if APACHE_CONF.exists():
        shutil.copy2(APACHE_CONF, backup)
    APACHE_CONF.write_text(content, encoding="utf-8")
    reload_apache_or_rollback(APACHE_CONF, backup)


def refresh_origin_pull_ca() -> bool:
    pem = fetch_text(ORIGIN_CA_URL).strip() + "\n"
    if "-----BEGIN CERTIFICATE-----" not in pem or "-----END CERTIFICATE-----" not in pem:
        raise RuntimeError("Fetched Origin Pull CA does not look like a PEM certificate")

    with tempfile.NamedTemporaryFile("w", suffix=".pem", delete=True, encoding="utf-8") as tmp:
        tmp.write(pem)
        tmp.flush()
        info = run(["openssl", "x509", "-in", tmp.name, "-noout", "-subject", "-checkend", "2592000"], check=False)
        if info.returncode != 0:
            raise RuntimeError(f"Origin Pull CA failed validation or expires within 30d: {info.stderr or info.stdout}")
        if "cloudflare" not in info.stdout.lower() or "origin pull" not in info.stdout.lower():
            raise RuntimeError(f"Unexpected Origin Pull CA subject: {info.stdout.strip()}")

    if ORIGIN_CA_PATH.exists() and ORIGIN_CA_PATH.read_text(encoding="utf-8") == pem:
        return False

    backup = ORIGIN_CA_PATH.with_suffix(".pem.bak")
    if ORIGIN_CA_PATH.exists():
        shutil.copy2(ORIGIN_CA_PATH, backup)
    ORIGIN_CA_PATH.write_text(pem, encoding="utf-8")
    ORIGIN_CA_PATH.chmod(0o644)
    reload_apache_or_rollback(ORIGIN_CA_PATH, backup)
    return True


def current_cf_ufw_cidrs() -> set[str]:
    out = run(["ufw", "show", "added"]).stdout
    existing: set[str] = set()
    for line in out.splitlines():
        if UFW_COMMENT not in line:
            continue
        m = re.search(r"\bfrom\s+(\S+)\s+to\s+any\s+port\s+80,443\b", line)
        if m:
            existing.add(str(ipaddress.ip_network(m.group(1), strict=False)))
    return existing


def update_ufw(desired_list: list[str]) -> None:
    desired = set(desired_list)
    existing = current_cf_ufw_cidrs()

    for cidr in sorted(desired - existing):
        run(["ufw", "allow", "proto", "tcp", "from", cidr, "to", "any", "port", "80,443", "comment", UFW_COMMENT])

    for cidr in sorted(existing - desired):
        run(["ufw", "--force", "delete", "allow", "proto", "tcp", "from", cidr, "to", "any", "port", "80,443"])

    for port_spec in ("80/tcp", "443/tcp"):
        while True:
            res = run(["ufw", "--force", "delete", "allow", port_spec], check=False)
            if res.returncode != 0 or "Could not delete non-existent rule" in (res.stdout + res.stderr):
                break


def main() -> int:
    force = "--force" in sys.argv[1:]
    v4 = fetch_cidrs(IPV4_URL, version=4, minimum=5)
    v6 = fetch_cidrs(IPV6_URL, version=6, minimum=3)
    desired = v4 + v6
    desired_text = "\n".join(desired) + "\n"

    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    ips_changed = force or not (STATE_FILE.exists() and APACHE_CONF.exists() and STATE_FILE.read_text(encoding="utf-8") == desired_text)
    if ips_changed:
        update_apache_remoteip(v4, v6)
        update_ufw(desired)
        STATE_FILE.write_text(desired_text, encoding="utf-8")
        print(f"Updated Apache mod_remoteip and UFW for {len(v4)} IPv4 + {len(v6)} IPv6 Cloudflare CIDRs.")
    else:
        print(f"Cloudflare IPs unchanged ({len(v4)} IPv4, {len(v6)} IPv6).")

    if refresh_origin_pull_ca():
        print(f"Updated Cloudflare Origin Pull CA at {ORIGIN_CA_PATH} and reloaded Apache.")
    else:
        print("Cloudflare Origin Pull CA unchanged.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
