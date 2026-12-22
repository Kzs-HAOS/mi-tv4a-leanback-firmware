#!/usr/bin/env python3
"""Build sanitized release package from the working directory."""
import os, shutil, base64

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
pkg = os.path.join(root, "release_pkg")
for d in ("scripts", "tools", "roottools", "docs"):
    os.makedirs(os.path.join(pkg, d), exist_ok=True)

def sanitize(text):
    text = text.replace("<WIFI_PASSWORD><GATEWAY_PASSWORD>", "<WIFI_PASSWORD><GATEWAY_PASSWORD>")
    text = text.replace("<WIFI_PASSWORD>", "<WIFI_PASSWORD>")
    text = text.replace("<GATEWAY_PASSWORD>", "<GATEWAY_PASSWORD>")
    text = text.replace("<TV_SERIAL>", "<TV_SERIAL>")
    return text

def copy_text(src, dst):
    try:
        with open(src, "r", encoding="utf-8", errors="replace") as f:
            data = f.read()
    except Exception as e:
        print("SKIP", src, e)
        return
    with open(dst, "w", encoding="utf-8", newline="\n") as f:
        f.write(sanitize(data))

top_scripts = ["install-recovery-2.sh", "netwatch_v4.sh", "check_nw.sh",
               "disable_xiaomi.sh", "fullcheck.sh", "verify_apps.sh",
               "ir_v2.sh", "suprefs.xml"]
for name in top_scripts:
    p = os.path.join(root, name)
    if os.path.exists(p):
        copy_text(p, os.path.join(pkg, "scripts", name))

for name in ["netwatch_v6.sh", "perfmax.sh", "setup_adb_dnat.sh", "adb_daemon.sh",
             "install-recovery-final.sh", "verify_final.sh", "post_flash_check.py"]:
    p = os.path.join(root, "tools", name)
    if os.path.exists(p):
        sub = "scripts" if name.endswith(".sh") else "tools"
        copy_text(p, os.path.join(pkg, sub, name))

tools_dir = os.path.join(root, "tools")
for name in sorted(os.listdir(tools_dir)):
    p = os.path.join(tools_dir, name)
    if os.path.isfile(p) and name.lower().endswith((".py", ".ps1", ".sh")):
        copy_text(p, os.path.join(pkg, "tools", name))

rt_dir = os.path.join(root, "roottools")
for name in sorted(os.listdir(rt_dir)):
    p = os.path.join(rt_dir, name)
    if os.path.isfile(p) and (name.endswith(".url") or name.endswith(".json")):
        shutil.copy2(p, os.path.join(pkg, "roottools", name))

for b64, out in [("wpa.b64", "wpa_kzs.conf.example"), ("wcs.b64", "wcs_kzs.xml.example")]:
    data = base64.b64decode(open(os.path.join(root, b64), "rb").read()).decode("utf-8", "replace")
    with open(os.path.join(pkg, "scripts", out), "w", encoding="utf-8", newline="\n") as f:
        f.write(sanitize(data))

for d in ("scripts", "tools", "roottools", "docs"):
    print(d, len(os.listdir(os.path.join(pkg, d))))
