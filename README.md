# orbit

A minimal, practical desktop shell for Arch Linux + Hyprland, written in Quickshell / QML.
One shell that will replace the power menu, Waybar, swaync and rofi of my dotfiles, built from
scratch one lesson at a time.

## Layout

```
src/
├── shell.qml        the only entry file: lists the panels
├── config/          Theme (colors, sizes)
├── components/      shared drawing pieces: Button, Slider, Toggle
├── services/        shared data: Audio, Network (draw nothing)
└── modules/<name>/  one folder per panel
notes/               lessons and exercises (Obsidian vault, Vietnamese)
```

Imports use the `qs.` prefix for `src/` (`qs.config`, `qs.components`, `qs.modules.power`).

## Run

```
qs -p src
```
