#!/usr/bin/env bash
# Browser/IP hygiene for the local proxy (127.0.0.1:10808).
#
# Applies, idempotently and without sudo:
#   - GNOME system proxy -> 127.0.0.1:10808
#   - Chrome/Chromium user desktop overrides that disable WebRTC leaks + QUIC
#   - Firefox user.js prefs: system proxy, WebRTC off, HTTP/3 off, IPv6 DNS off
#
# The proxy itself (xray/v2rayN mixed inbound on 10808) is expected to already
# be running. Full description: Obsidian-Notes/IT/VPN/Локальный прокси.md
set -euo pipefail

PROXY_HOST="127.0.0.1"
PROXY_PORT="10808"
CHROME_FLAGS="--webrtc-ip-handling-policy=disable_non_proxied_udp --disable-quic"

log() { printf '==> %s\n' "$*"; }

# --- GNOME system proxy ---------------------------------------------------
if command -v gsettings >/dev/null 2>&1; then
  log "GNOME proxy -> $PROXY_HOST:$PROXY_PORT"
  gsettings set org.gnome.system.proxy mode 'manual'
  gsettings set org.gnome.system.proxy use-same-proxy false
  for proto in http https socks; do
    gsettings set "org.gnome.system.proxy.$proto" host "$PROXY_HOST"
    gsettings set "org.gnome.system.proxy.$proto" port "$PROXY_PORT"
  done
  gsettings set org.gnome.system.proxy ignore-hosts \
    "['localhost', '127.0.0.0/8', '::1', '*.local', '10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16']"
else
  log "gsettings not found, skipping system proxy"
fi

# --- Chrome / Chromium desktop overrides ---------------------------------
log "Chrome/Chromium desktop overrides"
mkdir -p "$HOME/.local/share/applications"
python3 - "$CHROME_FLAGS" <<'PY'
import pathlib, re, shutil, sys

flags = sys.argv[1]
sources = [
    "/usr/share/applications/google-chrome.desktop",
    "/usr/share/applications/com.google.Chrome.desktop",
    "/usr/share/applications/chromium-browser.desktop",
    "/var/lib/snapd/desktop/applications/chromium_chromium.desktop",
]
dest_dir = pathlib.Path.home() / ".local/share/applications"

for src in sources:
    s = pathlib.Path(src)
    if not s.exists():
        continue
    dst = dest_dir / s.name
    if dst.exists() and flags in dst.read_text():
        print(f"    ok (already): {dst.name}")
        continue
    text = s.read_text()
    out = []
    for line in text.splitlines():
        if line.startswith("Exec="):
            m = re.match(r"Exec=(\S+)(.*)$", line)
            if m:
                line = f"Exec={m.group(1)} {flags}{m.group(2)}"
        out.append(line)
    dst.write_text("\n".join(out) + "\n")
    print(f"    wrote: {dst.name}")
PY

# --- Firefox user.js ------------------------------------------------------
log "Firefox user.js"
python3 - <<'PY'
import pathlib

prefs = [
    'user_pref("network.proxy.type", 5);',
    'user_pref("network.proxy.no_proxies_on", "localhost, 127.0.0.1, ::1, *.local");',
    'user_pref("media.peerconnection.enabled", false);',
    'user_pref("media.peerconnection.ice.no_host", true);',
    'user_pref("media.navigator.enabled", false);',
    'user_pref("network.http.http3.enable", false);',
    'user_pref("network.dns.disableIPv6", true);',
]

roots = [pathlib.Path.home() / ".mozilla/firefox", pathlib.Path.home() / ".local/share"]
profiles = set()
for root in roots:
    if not root.exists():
        continue
    for p in root.rglob("prefs.js"):
        profiles.add(p.parent)

for prof in sorted(profiles):
    uj = prof / "user.js"
    existing = uj.read_text() if uj.exists() else ""
    missing = [p for p in prefs if p not in existing]
    if not missing:
        print(f"    ok (already): {uj}")
        continue
    with uj.open("a") as f:
        if existing and not existing.endswith("\n"):
            f.write("\n")
        f.write("\n// Local proxy hygiene\n")
        f.write("\n".join(missing) + "\n")
    print(f"    updated: {uj}")
PY

log "Done. Restart Chrome and Firefox to apply."
log "Check: https://ipleak.net/ (new tab) -> proxy IP, no WebRTC candidates."
