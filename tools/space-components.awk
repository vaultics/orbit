# space-components.awk: put one empty line before every inline `component X:` (and the
# comment lines right above it). qmlformat 6.12 keeps objects apart (ObjectsSpacing) but
# packs inline components together, and no .qmlformat.ini key changes that.
# Used after qmlformat by tools/format-qml.sh and by Neovim's format on save.
{ line[NR] = $0 }
END {
    for (i = 1; i <= NR; i++) {
        if (line[i] ~ /^[ \t]*component[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*:/) {
            j = i
            while (j > 1 && line[j - 1] ~ /^[ \t]*\/\//) j--
            mark[j] = 1
        }
    }
    for (i = 1; i <= NR; i++) {
        if (mark[i] && i > 1 && line[i - 1] !~ /^[ \t]*$/ && line[i - 1] !~ /\{[ \t]*$/) print ""
        print line[i]
    }
}
