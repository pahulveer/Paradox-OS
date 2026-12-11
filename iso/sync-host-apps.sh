#!/usr/bin/env bash
set -euo pipefail

REPO="$HOME/Paradox-OS"
BASE_KS="$REPO/iso/paradox-live.ks"
OUT_KS="$REPO/iso/paradox-live-synced.ks"

python3 - "$BASE_KS" "$OUT_KS" << 'PY'
import configparser, glob, os, re, subprocess, sys

base_ks, out_ks = sys.argv[1:3]
with open(base_ks, "r", encoding="utf-8") as f:
    ks = f.read()

releasever = subprocess.check_output(["rpm", "-E", "%fedora"], text=True).strip()
basearch = subprocess.check_output(["uname", "-m"], text=True).strip()

# 1. Discover enabled third-party DNF repositories (e.g., VS Code, Chrome, Brave)
extra_repos = []
skip_prefixes = ("fedora", "rpmfusion", "updates", "openh264")
for repo_file in sorted(glob.glob("/etc/yum.repos.d/*.repo")):
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        cp.read(repo_file, encoding="utf-8")
    except Exception:
        continue
    for sec in cp.sections():
        if sec.lower().startswith(skip_prefixes):
            continue
        if cp.get(sec, "enabled", fallback="1").strip() != "1":
            continue
        baseurl = cp.get(sec, "baseurl", fallback="").strip()
        metalink = cp.get(sec, "metalink", fallback="").strip()
        if baseurl:
            url = baseurl.replace("$releasever", releasever).replace("$basearch", basearch)
            extra_repos.append(f'repo --name="{sec}" --baseurl="{url}"')
        elif metalink:
            url = metalink.replace("$releasever", releasever).replace("$basearch", basearch)
            extra_repos.append(f'repo --name="{sec}" --metalink="{url}"')

# 2. Collect user-installed RPM packages (excluding host-only -devel headers & kernels)
existing_pkgs = set()
m_pkg = re.search(r'%packages[^\n]*\n(.*?)%end', ks, re.DOTALL)
if m_pkg:
    for line in m_pkg.group(1).splitlines():
        s = line.strip()
        if s and not s.startswith("#") and not s.startswith("@"):
            existing_pkgs.add(s.lstrip("-"))

user_rpms = []
try:
    out = subprocess.check_output(["dnf", "repoquery", "-q", "--userinstalled", "--qf", "%{name}\n"], text=True)
    for pkg in sorted(set(out.splitlines())):
        pkg = pkg.strip()
        if not pkg or pkg in existing_pkgs:
            continue
        if pkg.endswith("-devel") or pkg.startswith(("kernel", "lorax", "anaconda")):
            continue
        user_rpms.append(pkg)
except Exception as e:
    print(f"Warning: could not query userinstalled RPMs: {e}", file=sys.stderr)

# 3. Collect installed Flatpak application IDs
flatpaks = []
try:
    out = subprocess.check_output(["flatpak", "list", "--app", "--columns=application"], text=True, stderr=subprocess.DEVNULL)
    for app_id in sorted(set(out.splitlines())):
        app_id = app_id.strip()
        if app_id and "." in app_id:
            flatpaks.append(app_id)
except Exception:
    pass

# Inject third-party repos right before %packages
if extra_repos:
    repo_block = "\n# Auto-synced Third-Party Repositories\n" + "\n".join(extra_repos) + "\n\n%packages"
    ks = ks.replace("\n%packages", repo_block, 1)

# Inject user-installed RPMs at the end of %packages
if user_rpms:
    rpm_block = "\n# Auto-synced User-Installed RPMs\n" + "\n".join(user_rpms) + "\n%end"
    ks = re.sub(r'(%packages[^\n]*\n.*?)%end', lambda m: m.group(1) + rpm_block, ks, count=1, flags=re.DOTALL)

# Inject Flatpak app installs into %post
if flatpaks:
    fp_cmds = "\n# Auto-synced Flatpak Apps\n" + "\n".join(
        f"flatpak install -y --noninteractive flathub {fid} || true" for fid in flatpaks
    ) + "\n%end"
    idx = ks.rfind("%end")
    if idx != -1:
        ks = ks[:idx] + fp_cmds

with open(out_ks, "w", encoding="utf-8") as f:
    f.write(ks)

print(f"Synced {len(extra_repos)} extra repos, {len(user_rpms)} user RPMs, and {len(flatpaks)} Flatpaks into {out_ks}")
PY

ksvalidator "$OUT_KS"
