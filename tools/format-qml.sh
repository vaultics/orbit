#!/bin/sh
# format-qml.sh: format the QML files of src/ with qmlformat (settings: .qmlformat.ini).
#   sh tools/format-qml.sh            format every QML file in place
#   sh tools/format-qml.sh --check    only list the files that are not formatted (exit 1 if any)
#   sh tools/format-qml.sh --check --staged    the same, for the files staged for commit
# A file that contains "qmlformat off" is skipped: Theme.qml and Config.qml keep their
# hand-aligned columns (qmlformat's own "qmlformat off" does not survive NormalizeOrder).
set -eu

QMLFORMAT=${QMLFORMAT:-/usr/lib/qt6/bin/qmlformat}
cd "$(git rev-parse --show-toplevel)"

check=0
staged=0
for arg in "$@"; do
    case "$arg" in
        --check) check=1 ;;
        --staged) staged=1 ;;
        *) echo "usage: format-qml.sh [--check] [--staged]" >&2; exit 2 ;;
    esac
done

if [ "$staged" = 1 ]; then
    files=$(git diff --cached --name-only --diff-filter=ACMR -- '*.qml')
else
    files=$(git ls-files --cached --others --exclude-standard -- '*.qml')
fi

bad=""
for f in $files; do
    grep -q "qmlformat off" "$f" && continue
    if [ "$check" = 1 ]; then
        # --staged checks what will be committed, not the working copy
        # (in /tmp, not next to the file: a new file in src/ makes a running qs reload)
        if [ "$staged" = 1 ]; then
            tmp=$(mktemp --suffix=.qml)
            git show ":$f" > "$tmp"
        else
            tmp=$f
        fi
        if ! "$QMLFORMAT" -s .qmlformat.ini "$tmp" | cmp -s - "$tmp"; then
            bad="$bad $f"
        fi
        [ "$tmp" != "$f" ] && rm -f "$tmp"
    else
        "$QMLFORMAT" -s .qmlformat.ini -i "$f"
    fi
done

if [ -n "$bad" ]; then
    echo "Not formatted (save it in Neovim, or run: npm run format):"
    for f in $bad; do echo "  $f"; done
    exit 1
fi
