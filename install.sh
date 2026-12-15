#!/usr/bin/env bash
# install.sh: install orbit for this user, on top of the dotfiles-hyprland base.
#   ./install.sh              check what orbit needs, then install or update it
#   ./install.sh --uninstall  remove everything it installed
# What it installs (nothing else is touched, and nothing is overwritten):
#   ~/.config/quickshell/orbit      link to src/        -> `qs -c orbit` runs it
#   ~/.config/orbit/hyprland.lua    link to hyprland.lua -> orbit's binds and layer rules
#   ~/.config/systemd/user/orbit.service (a copy)        -> starts with every login
# Safe to run again: it updates what is there.
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
shell_link="$conf/quickshell/orbit"
hypr_link="$conf/orbit/hyprland.lua"
unit="$conf/systemd/user/orbit.service"
hypr_main="$conf/hypr/hyprland.lua"

# Link $1 -> $2, unless something else already sits at $1
link() {
    if [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; then
        echo "  ok       $1"
    elif [ -e "$1" ] || [ -L "$1" ]; then
        echo "  stop     $1 exists and is not orbit's: move it away, then run again" >&2
        exit 1
    else
        mkdir -p "$(dirname "$1")"
        ln -s "$2" "$1"
        echo "  linked   $1"
    fi
}

# Reload Hyprland only when we run inside it
reload_hyprland() {
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl reload >/dev/null && echo "  Hyprland reloaded"
    fi
}

if [ "${1:-}" = "--uninstall" ]; then
    echo "==> Removing orbit"
    systemctl --user disable --now orbit.service 2>/dev/null || true
    rm -f "$unit"
    systemctl --user daemon-reload
    for l in "$shell_link" "$hypr_link"; do
        if [ -L "$l" ]; then rm "$l"; echo "  removed  $l"; fi
    done
    reload_hyprland
    echo "Done. The source in $repo is left as it is."
    exit 0
fi

# ---- 1. What orbit needs: print the fix, install nothing ------------------------------
missing=0
ok()   { echo "  ok       $1"; }
miss() { echo "  missing  $1  ->  $2"; missing=1; }
need_cmd()    { if command -v "$1" >/dev/null; then ok "$1"; else miss "$1" "$2"; fi; }
need_font()   { if fc-list -q "$1"; then ok "font $1"; else miss "font $1" "$2"; fi; }
need_script() { if [ -x "$HOME/.local/bin/$1" ]; then ok "$HOME/.local/bin/$1"; else miss "$HOME/.local/bin/$1" "from dotfiles-hyprland/bin"; fi; }

echo "==> What orbit needs"
need_cmd qs        "sudo pacman -S quickshell"
need_cmd pw-play   "sudo pacman -S pipewire-audio"
need_cmd Hyprland  "sudo pacman -S hyprland"
need_cmd matugen   "sudo pacman -S matugen"
need_font "Google Sans Flex"   "copy GoogleSansFlex.ttf to ~/.local/share/fonts, then fc-cache -f"
need_font "FiraCode Nerd Font" "sudo pacman -S ttf-firacode-nerd"
need_script sleep-now
need_script force-quit
if [ "$missing" -ne 0 ]; then
    echo "Add what is missing, then run ./install.sh again."
    exit 1
fi

# ---- 2. Hyprland part: check it before Hyprland ever loads it -------------------------
echo "==> Hyprland"
if ! Hyprland --verify-config -c "$repo/hyprland.lua" >/dev/null 2>&1; then
    echo "  stop     hyprland.lua has an error: Hyprland --verify-config -c $repo/hyprland.lua" >&2
    exit 1
fi
link "$hypr_link" "$repo/hyprland.lua"
if ! grep -qF "/.config/orbit/hyprland.lua" "$hypr_main" 2>/dev/null; then
    echo "  note     $hypr_main does not load orbit's file yet. Add before the end:"
    echo '             local ui = os.getenv("HOME") .. "/.config/orbit/hyprland.lua"'
    echo '             local u = io.open(ui)'
    echo '             if u then u:close(); pcall(dofile, ui) end'
fi

# ---- 3. The shell and its service ----------------------------------------------------
echo "==> Shell"
link "$shell_link" "$repo/src"
mkdir -p "$(dirname "$unit")"
cp "$repo/orbit.service" "$unit"
systemctl --user daemon-reload
systemctl --user enable orbit.service >/dev/null 2>&1
qs kill -c orbit >/dev/null 2>&1 || true      # one started by hand would hold the IPC name
systemctl --user restart orbit.service
echo "  orbit.service enabled and running"

reload_hyprland
echo "Done: press SUPER+Escape. Remove with: ./install.sh --uninstall"
