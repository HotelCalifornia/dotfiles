if command -v bat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"
elif command -v most >/dev/null 2>&1; then
    export PAGER="most"
fi
