#!/usr/bin/env bash
# install.sh: install orbit, a Quickshell desktop shell for Hyprland.
#   ./install.sh               install or update (copies the shell; edits in the repo stay
#                              off the desktop until you run it again); asks how to join
#                              your Hyprland config
#   ./install.sh --add         keep your Hyprland config and add orbit's line to it
#   ./install.sh --replace     use the ricequark/dotfiles base instead (yours is backed up)
#   ./install.sh --uninstall   remove orbit and undo what the install changed
#
# orbit joins Hyprland through one file, ~/.config/ricequark/shell.lua. The ricequark base
# config already loads it. Another config gets a small block added at its end (--add), or
# is replaced by the base (--replace). Everything changed is backed up in
# ~/.local/state/orbit and put back by --uninstall.
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/orbit"
base_url="https://github.com/ricequark/dotfiles"
base_dir="$state/base"                       # the base config, when --replace cloned it

shell_link="$conf/quickshell/orbit"        # a copy of src/, not a link: see place()
hook_link="$conf/ricequark/shell.lua"
unit="$conf/systemd/user/orbit.service"
hypr="$conf/hypr/hyprland.lua"

mark_begin="-- >>> orbit (added by orbit/install.sh, removed by --uninstall) >>>"
mark_end="-- <<< orbit <<<"

say()  { echo "  $*"; }
stop() { echo "  stop: $*" >&2; exit 1; }

# Ours: a copy made by this script (it holds the .orbit marker), or a link to this repo
# left by an older install.sh that linked instead of copying
ours() {
    [ -e "$1/.orbit" ] || [ -e "$1.orbit" ] \
        || { [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; }
}

# Copy $2 to $1, unless something that is not ours already sits at $1. The copy is built
# next to $1, then swapped in, so a failed copy never leaves half a shell.
place() {
    if [ -e "$1" ] || [ -L "$1" ]; then
        ours "$1" "$2" || stop "$1 exists and is not orbit's: move it away, then run again"
    fi
    mkdir -p "$(dirname "$1")"
    rm -rf "$1.new"
    cp -R "$2" "$1.new"
    rm -rf "$1"
    mv "$1.new" "$1"
    say "copied   $2 -> $1"
}

reload_hyprland() {
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl reload >/dev/null && say "Hyprland reloaded"
    fi
}

# ---- uninstall --------------------------------------------------------------------------
if [ "${1:-}" = "--uninstall" ]; then
    echo "==> Removing orbit"
    systemctl --user disable --now orbit.service 2>/dev/null || true
    rm -f "$unit"
    systemctl --user daemon-reload
    if ours "$shell_link" "$repo/src"; then rm -rf "$shell_link"; say "removed  $shell_link"; fi
    if ours "$hook_link" "$repo/shell.lua"; then rm -f "$hook_link" "$hook_link.orbit"; say "removed  $hook_link"; fi
    rmdir "$conf/ricequark" 2>/dev/null || true
    mode=$(cat "$state/mode" 2>/dev/null || echo none)
    case "$mode" in
        add)
            # Take out only our block, so later edits of yours stay
            if [ -f "$hypr" ] && grep -qF -- "$mark_begin" "$hypr"; then
                sed -i "\|^$mark_begin\$|,\|^$mark_end\$|d" "$hypr"
                say "removed orbit's lines from $hypr"
            fi ;;
        replace)
            "$base_dir/install.sh" --uninstall
            say "your own configs are back" ;;
    esac
    rm -rf "$state"
    reload_hyprland
    echo "Done. The source in $repo is left as it is."
    exit 0
fi

# ---- 1. what orbit needs (prints the fix, installs nothing) -----------------------------
missing=0
need() {   # $1 = command, $2 = fix
    if command -v "$1" >/dev/null; then say "ok       $1"; else say "missing  $1  ->  $2"; missing=1; fi
}
echo "==> What orbit needs"
need Hyprland "sudo pacman -S hyprland"
need qs       "sudo pacman -S quickshell"
need pw-play  "sudo pacman -S pipewire-audio"
need jq       "sudo pacman -S jq"
if fc-list -q "FiraCode Nerd Font"; then say "ok       FiraCode Nerd Font"
else say "missing  FiraCode Nerd Font  ->  sudo pacman -S ttf-firacode-nerd"; missing=1; fi
if [ "$missing" -ne 0 ]; then
    echo "Add what is missing, then run ./install.sh again."
    exit 1
fi

# ---- 2. how orbit joins Hyprland ---------------------------------------------------------
echo "==> Hyprland config"
mode=$(cat "$state/mode" 2>/dev/null || echo "")
if grep -qsF "/.config/ricequark/shell.lua" "$hypr"; then
    # The ricequark base, or a config that already loads orbit
    [ -n "$mode" ] || mode=none
    say "ok       $hypr loads orbit"
else
    choice=${1:-}
    if [ -z "$choice" ]; then
        if [ -f "$hypr" ]; then
            echo "  You have your own Hyprland config. orbit can:"
            echo "    a) add a small block at the end of it (a copy is kept first)"
            echo "    r) replace it with the ricequark base config (yours is moved to a backup)"
        else
            echo "  No Hyprland config yet: orbit installs the ricequark base config."
        fi
        if [ ! -t 0 ]; then stop "run it in a terminal, or pass --add or --replace"; fi
        if [ -f "$hypr" ]; then read -rp "  a / r / quit [a]: " c; else read -rp "  continue? [Y/n]: " c; fi
        case "${c:-default}" in
            a|default) choice=--add ;;
            r)         choice=--replace ;;
            Y|y)       choice=--replace ;;
            *)         echo "  nothing changed"; exit 0 ;;
        esac
        [ -f "$hypr" ] || choice=--replace
    fi
    case "$choice" in
        --add)
            [ -f "$hypr" ] || stop "no $hypr to add to: use --replace"
            mkdir -p "$state/backup"
            [ -f "$state/backup/hyprland.lua" ] || cp "$hypr" "$state/backup/hyprland.lua"
            # end the last line first if it has no newline, so the block starts on its own
            [ -z "$(tail -c 1 "$hypr")" ] || echo >> "$hypr"
            cat >> "$hypr" <<EOT
$mark_begin
do
    local path = os.getenv("HOME") .. "/.config/ricequark/shell.lua"
    local f = io.open(path)
    if f then f:close(); pcall(dofile, path) end
end
$mark_end
EOT
            mode=add
            say "added    orbit's block to $hypr (copy: $state/backup/hyprland.lua)" ;;
        --replace)
            if [ ! -x "$base_dir/install.sh" ]; then
                command -v git >/dev/null || stop "git is needed: sudo pacman -S git"
                mkdir -p "$state"
                git clone -q "$base_url" "$base_dir" || stop "could not download $base_url"
            fi
            say "packages for the base: $base_dir/packages.txt"
            "$base_dir/install.sh"
            mode=replace ;;
        *) stop "unknown option: $choice (try --add, --replace or --uninstall)" ;;
    esac
fi
mkdir -p "$state"
echo "$mode" > "$state/mode"

# ---- 3. orbit itself ---------------------------------------------------------------------
echo "==> orbit"
Hyprland --verify-config -c "$repo/shell.lua" >/dev/null 2>&1 \
    || stop "shell.lua has an error: Hyprland --verify-config -c $repo/shell.lua"
place "$hook_link" "$repo/shell.lua" && touch "$hook_link.orbit"
place "$shell_link" "$repo/src" && touch "$shell_link/.orbit"
mkdir -p "$(dirname "$unit")"
cp "$repo/orbit.service" "$unit"
systemctl --user daemon-reload
systemctl --user enable orbit.service >/dev/null 2>&1
qs kill -c orbit >/dev/null 2>&1 || true      # one started by hand would hold the IPC name
systemctl --user restart orbit.service
say "orbit.service enabled and running"

reload_hyprland
echo "Done: press SUPER+Escape. Remove with: ./install.sh --uninstall"
