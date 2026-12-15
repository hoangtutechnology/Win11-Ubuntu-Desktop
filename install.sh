#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
USER_HOME="${HOME:?HOME must be set}"
DATA_HOME="${XDG_DATA_HOME:-$USER_HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$USER_HOME/.config}"
PROJECT_PATH="${1:-}"
PROJECT_LABEL="${2:-}"

mkdir -p "$USER_HOME/.themes" "$DATA_HOME/icons" "$USER_HOME/.local/bin" \
  "$CONFIG_HOME/autostart" "$CONFIG_HOME/gtk-3.0" "$USER_HOME/.local/state/win11-ubuntu-desktop/backups"

cp -a "$ROOT_DIR/assets/themes/HoangTuTech-Win11" "$USER_HOME/.themes/"
cp -a "$ROOT_DIR/assets/icons/HoangTuTech-Win11" "$DATA_HOME/icons/"
# Preserve official Google Chrome logo if installed locally instead of faded theme override
if [[ -f /opt/google/chrome/product_logo_256.png ]]; then
  find "$DATA_HOME/icons/Fluent"* "$DATA_HOME/icons/.Fluent"* -iname '*google-chrome*' -delete 2>/dev/null || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f "$DATA_HOME/icons/HoangTuTech-Win11" >/dev/null 2>&1 || true
fi
install -m 644 "$ROOT_DIR/assets/icons/hoangtutech-win11-start.svg" "$DATA_HOME/icons/hoangtutech-win11-start.svg"
install -m 644 "$ROOT_DIR/assets/icons/windows11-start.svg" "$DATA_HOME/icons/windows11-start.svg"
install -m 644 "$ROOT_DIR/assets/icons/windows11-search.svg" "$DATA_HOME/icons/windows11-search.svg"
install -m 755 "$ROOT_DIR/src/system_stats_widget.py" "$USER_HOME/.local/bin/system_stats_widget.py"

ARC_ID="hoangtutech-menu@hoangtutechnology.github.io"
ARC_SOURCE="$ROOT_DIR/extensions/hoangtutech-menu"
ARC_DEST="$DATA_HOME/gnome-shell/extensions/$ARC_ID"
ARC_BACKUP="$USER_HOME/.local/state/win11-ubuntu-desktop/backups/$ARC_ID-$(date +%Y%m%d-%H%M%S)"
DTP_ID="dash-to-panel@jderose9.github.com"
DTP_DEST="$DATA_HOME/gnome-shell/extensions/$DTP_ID"
UT_ID="user-theme@gnome-shell-extensions.gcampax.github.com"
mkdir -p "$(dirname -- "$ARC_DEST")"

# Auto-install Dash-to-Panel matching current GNOME Shell version if missing
if [[ ! -d "$DTP_DEST" && ! -d "/usr/share/gnome-shell/extensions/$DTP_ID" ]] \
   && command -v gnome-shell >/dev/null 2>&1 \
   && command -v python3 >/dev/null 2>&1 \
   && command -v curl >/dev/null 2>&1 \
   && command -v unzip >/dev/null 2>&1; then
  SHELL_MAJOR="$(gnome-shell --version | sed -E 's/[^0-9]*([0-9]+).*/\1/' || true)"
  if [[ -n "$SHELL_MAJOR" ]]; then
    DTP_URL="$(python3 - "$SHELL_MAJOR" <<'PY' 2>/dev/null || true
import json, sys, urllib.request
ver = sys.argv[1]
url = f"https://extensions.gnome.org/extension-info/?uuid=dash-to-panel@jderose9.github.com&shell_version={ver}"
req = urllib.request.Request(url, headers={"User-Agent": "HoangTuTech-Win11-Installer"})
data = json.loads(urllib.request.urlopen(req, timeout=20).read().decode())
if data.get("download_url"):
    print("https://extensions.gnome.org" + data["download_url"])
PY
)"
    if [[ -n "$DTP_URL" ]]; then
      printf 'Installing Dash-to-Panel for GNOME Shell %s...\n' "$SHELL_MAJOR"
      TMP_DTP_ZIP="$(mktemp --suffix=.zip)"
      if curl -fsSL "$DTP_URL" -o "$TMP_DTP_ZIP"; then
        mkdir -p "$DTP_DEST"
        unzip -oq "$TMP_DTP_ZIP" -d "$DTP_DEST"
        if [[ -d "$DTP_DEST/schemas" ]] && command -v glib-compile-schemas >/dev/null 2>&1; then
          glib-compile-schemas "$DTP_DEST/schemas"
        fi
      fi
      rm -f "$TMP_DTP_ZIP"
    fi
  fi
fi

if command -v gnome-extensions >/dev/null 2>&1; then
  gnome-extensions disable arcmenu@arcmenu.com >/dev/null 2>&1 || true
  gnome-extensions disable "$ARC_ID" >/dev/null 2>&1 || true
fi
if [[ -d "$ARC_DEST" ]]; then
  mv "$ARC_DEST" "$ARC_BACKUP"
  printf 'Backed up existing HoangTuTech Menu to %s\n' "$ARC_BACKUP"
fi
cp -a "$ARC_SOURCE" "$ARC_DEST"
if command -v glib-compile-schemas >/dev/null 2>&1; then
  glib-compile-schemas "$ARC_DEST/schemas"
fi

install -m 755 "$ROOT_DIR/scripts/apply_win11_on_login.sh" "$USER_HOME/.local/bin/apply_win11_on_login.sh"

cat > "$CONFIG_HOME/autostart/win11-theme.desktop" <<DESKTOP_THEME
[Desktop Entry]
Type=Application
Name=HoangTuTech Win11 Theme Activator
Exec=/bin/bash "$USER_HOME/.local/bin/apply_win11_on_login.sh"
Terminal=false
X-GNOME-Autostart-enabled=true
DESKTOP_THEME

cat > "$CONFIG_HOME/autostart/system-stats-widget.desktop" <<DESKTOP_WIDGET
[Desktop Entry]
Type=Application
Name=HoangTuTech System Stats
Comment=Show CPU, memory, disk and Ethernet usage on the desktop
Exec=env GDK_BACKEND=x11 /usr/bin/python3 "$USER_HOME/.local/bin/system_stats_widget.py"
Terminal=false
X-GNOME-Autostart-enabled=true
DESKTOP_WIDGET

gsettings set org.gnome.desktop.interface gtk-theme 'HoangTuTech-Win11'
gsettings set org.gnome.desktop.interface icon-theme 'HoangTuTech-Win11'

# Prefer white Windows-11-style cursor theme without overriding custom local Win11 cursors
if [[ -d /usr/share/icons/Windows-11-Local || -d "$DATA_HOME/icons/Windows-11-Local" ]]; then
  gsettings set org.gnome.desktop.interface cursor-theme 'Windows-11-Local'
elif [[ -d /usr/share/icons/Bibata-Modern-Ice || -d "$DATA_HOME/icons/Bibata-Modern-Ice" ]]; then
  gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'
elif [[ -d /usr/share/icons/Bibata-Modern-Classic || -d "$DATA_HOME/icons/Bibata-Modern-Classic" ]]; then
  gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic'
else
  printf 'Windows 11 / Bibata cursor theme not found; keeping the current cursor.\n'
fi

# Align desktop icons from top-left downwards like Windows 11
if gsettings list-schemas | grep -Fxq 'org.gnome.shell.extensions.ding'; then
  gsettings set org.gnome.shell.extensions.ding start-corner 'top-left'
  gsettings set org.gnome.shell.extensions.ding show-home true
  gsettings set org.gnome.shell.extensions.ding show-trash true
fi

# Enable User Themes extension so GNOME Shell loads HoangTuTech-Win11 crisp dark taskbar text
if gnome-extensions list 2>/dev/null | grep -Fxq "$UT_ID"; then
  gnome-extensions enable "$UT_ID" >/dev/null 2>&1 || true
fi
UT_SCHEMA_DIR="/usr/share/gnome-shell/extensions/$UT_ID/schemas"
if [[ -d "$UT_SCHEMA_DIR" ]]; then
  GSETTINGS_SCHEMA_DIR="$UT_SCHEMA_DIR" gsettings set org.gnome.shell.extensions.user-theme name 'HoangTuTech-Win11' || true
elif gsettings list-schemas | grep -Fxq 'org.gnome.shell.extensions.user-theme'; then
  gsettings set org.gnome.shell.extensions.user-theme name 'HoangTuTech-Win11' || true
fi

if gnome-extensions list 2>/dev/null | grep -Fxq "$DTP_ID"; then
  gnome-extensions enable "$DTP_ID" || true
else
  printf 'Dash-to-Panel will activate after you log out and back in.\n'
fi
if gnome-extensions list 2>/dev/null | grep -Fxq "$ARC_ID"; then
  gnome-extensions disable "$ARC_ID" >/dev/null 2>&1 || true
  sleep 2
  gnome-extensions enable "$ARC_ID" || true
else
  gnome-extensions enable "$ARC_ID" >/dev/null 2>&1 || true
fi
if gnome-extensions list 2>/dev/null | grep -Fxq 'ubuntu-dock@ubuntu.com'; then
  gnome-extensions disable ubuntu-dock@ubuntu.com || true
fi

GSETTINGS_SCHEMA_DIR="$ARC_DEST/schemas" gsettings set org.gnome.shell.extensions.arcmenu menu-layout '11'
GSETTINGS_SCHEMA_DIR="$ARC_DEST/schemas" gsettings set org.gnome.shell.extensions.arcmenu menu-button-appearance 'Icon'
GSETTINGS_SCHEMA_DIR="$ARC_DEST/schemas" gsettings set org.gnome.shell.extensions.arcmenu menu-button-icon "$DATA_HOME/icons/hoangtutech-win11-start.svg"
GSETTINGS_SCHEMA_DIR="$ARC_DEST/schemas" gsettings set org.gnome.shell.extensions.arcmenu menu-button-icon-size 24
GSETTINGS_SCHEMA_DIR="$ARC_DEST/schemas" gsettings set org.gnome.shell.extensions.arcmenu win11-resource-monitor-visible false

DTP_SCHEMA_DIR=""
if [[ -d "$DTP_DEST/schemas" ]]; then
  DTP_SCHEMA_DIR="$DTP_DEST/schemas"
elif [[ -d "/usr/share/gnome-shell/extensions/$DTP_ID/schemas" ]]; then
  DTP_SCHEMA_DIR="/usr/share/gnome-shell/extensions/$DTP_ID/schemas"
fi

apply_dtp() {
  if [[ -n "$DTP_SCHEMA_DIR" ]]; then
    GSETTINGS_SCHEMA_DIR="$DTP_SCHEMA_DIR" gsettings "$@"
  else
    gsettings "$@"
  fi
}

if command -v gsettings >/dev/null 2>&1 && ([[ -n "$DTP_SCHEMA_DIR" ]] || gsettings list-schemas | grep -Fxq 'org.gnome.shell.extensions.dash-to-panel'); then
  apply_dtp set org.gnome.shell.extensions.dash-to-panel panel-position 'BOTTOM'
  apply_dtp set org.gnome.shell.extensions.dash-to-panel show-activities-button false
  apply_dtp set org.gnome.shell.extensions.dash-to-panel show-favorites true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel show-running-apps true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel show-apps-icon-file "$DATA_HOME/icons/windows11-search.svg"
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-use-custom-bg true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#EBF1F9'
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity 0.94
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-use-border true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-border-width 1
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-border-use-custom-color true
  apply_dtp set org.gnome.shell.extensions.dash-to-panel trans-border-custom-color 'rgba(255,255,255,0.48)'
  apply_dtp set org.gnome.shell.extensions.dash-to-panel appicon-margin 4
  apply_dtp set org.gnome.shell.extensions.dash-to-panel appicon-padding 6
  # Arrange taskbar elements like Windows 11: Start flush left (hide duplicate apps button), Clock at far right
  if command -v python3 >/dev/null 2>&1; then
    DTP_SCHEMA_DIR="$DTP_SCHEMA_DIR" python3 - <<'PY' || true
import json, os, subprocess
env = dict(os.environ)
if env.get("DTP_SCHEMA_DIR"):
    env["GSETTINGS_SCHEMA_DIR"] = env["DTP_SCHEMA_DIR"]
raw = subprocess.check_output(
    ["gsettings", "get", "org.gnome.shell.extensions.dash-to-panel", "panel-element-positions"],
    env=env, text=True
).strip()
if raw.startswith("'") and raw.endswith("'"):
    raw = raw[1:-1]
try:
    cfg = json.loads(raw)
except Exception:
    cfg = {}
if not cfg:
    cfg = {"0": [
        {"element": "showAppsButton", "visible": False, "position": "stackedTL"},
        {"element": "activitiesButton", "visible": False, "position": "stackedTL"},
        {"element": "leftBox", "visible": True, "position": "stackedTL"},
        {"element": "taskbar", "visible": True, "position": "stackedTL"},
        {"element": "centerBox", "visible": True, "position": "stackedBR"},
        {"element": "rightBox", "visible": True, "position": "stackedBR"},
        {"element": "systemMenu", "visible": True, "position": "stackedBR"},
        {"element": "dateMenu", "visible": True, "position": "stackedBR"},
        {"element": "desktopButton", "visible": True, "position": "stackedBR"},
    ]}
else:
    for mon, elems in cfg.items():
        for e in elems:
            if e.get("element") == "showAppsButton":
                e["visible"] = False
            if e.get("element") in ("systemMenu", "dateMenu", "rightBox"):
                e["position"] = "stackedBR"
        dm = [e for e in elems if e.get("element") == "dateMenu"]
        others = [e for e in elems if e.get("element") != "dateMenu"]
        out, inserted = [], False
        for e in others:
            if e.get("element") == "desktopButton" and dm:
                out.extend(dm)
                inserted = True
            out.append(e)
        if not inserted:
            out.extend(dm)
        cfg[mon] = out
subprocess.run(
    ["gsettings", "set", "org.gnome.shell.extensions.dash-to-panel", "panel-element-positions", json.dumps(cfg)],
    env=env, check=False
)
PY
  fi
fi

# Switch Google Chrome color theme only to Classic Light Blue (matches Windows 11 Chrome; adds no bookmarks or shortcuts)
CHROME_PREFS="$CONFIG_HOME/google-chrome/Default/Preferences"
if [[ -f "$CHROME_PREFS" ]] && command -v python3 >/dev/null 2>&1; then
  python3 - "$CHROME_PREFS" <<'PY' || true
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
data = json.loads(p.read_text(encoding="utf-8"))
data.setdefault("extensions", {}).setdefault("theme", {})["system_theme"] = 0
data["extensions"]["theme"].pop("id", None)
data.setdefault("browser", {})["custom_chrome_frame"] = True
data["browser"].setdefault("theme", {})["color_scheme2"] = 1
data["browser"]["theme"]["is_grayscale2"] = False
p.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
PY
fi

BOOKMARKS_FILE="$CONFIG_HOME/gtk-3.0/bookmarks"
touch "$BOOKMARKS_FILE"
grep -Fxq 'file:/// HoangTuTech-Server' "$BOOKMARKS_FILE" || printf 'file:/// HoangTuTech-Server\n' >> "$BOOKMARKS_FILE"
if [[ -n "$PROJECT_PATH" && -d "$PROJECT_PATH" ]]; then
  PROJECT_URI="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).resolve().as_uri())' "$PROJECT_PATH")"
  if [[ -z "$PROJECT_LABEL" ]]; then
    if [[ "$PROJECT_PATH" == "/var/www" ]]; then
      PROJECT_LABEL="HoangTuTech-Web"
    else
      PROJECT_LABEL="HoangTuTech-$(basename -- "$PROJECT_PATH")"
    fi
  fi
  grep -Fq "$PROJECT_URI $PROJECT_LABEL" "$BOOKMARKS_FILE" || printf '%s %s\n' "$PROJECT_URI" "$PROJECT_LABEL" >> "$BOOKMARKS_FILE"
fi

printf '\nInstalled HoangTuTech Windows 11 style GNOME setup. Log out and back in to activate all extensions.\n'
