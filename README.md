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
```

Imports use the `qs.` prefix for `src/` (`qs.config`, `qs.components`, `qs.modules.power`).

## Run

```
qs -p src
```

This runs the code in the repo, for working on it. The installed orbit (`./install.sh`)
is a copy in `~/.config/quickshell/orbit`: changes in the repo reach the desktop only when
you run `./install.sh` again.

## Contributing

Once after cloning: `npm install` (dev tools only; the shell needs no Node).

- **Commit messages** follow [Conventional Commits](https://www.conventionalcommits.org):
  `feat: system panel`, `fix: wifi bars`, `style: …`, `docs: …`, `build: …`.
  The subject starts lower case. A hook (husky + commitlint) refuses other messages.
- **QML format**: `qmlformat` with `.qmlformat.ini`. It sorts the attributes of every
  object (id, properties, signals, functions, bindings A to Z, handlers, children), so
  there is no order to remember. Neovim formats on save; `npm run format` does all files.
  A hook refuses a commit with an unformatted QML file.
- Files with `// qmlformat off` (Theme.qml, Config.qml) are skipped: they keep their
  hand-aligned columns.
