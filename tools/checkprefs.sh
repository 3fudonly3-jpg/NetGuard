#!/bin/sh
#apt-get install meld
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
V14="$REPO_ROOT/app/src/main/res/xml-v14/preferences.xml"
V21="$REPO_ROOT/app/src/main/res/xml-v21/preferences.xml"
FORCE_DIFF=0

case "${1:-}" in
    --diff) FORCE_DIFF=1 ;;
    -h|--help)
        echo "Usage: $(basename -- "$0") [--diff]" >&2
        exit 0
        ;;
    "") ;;
    *)
        echo "Usage: $(basename -- "$0") [--diff]" >&2
        exit 2
        ;;
esac

for f in "$V14" "$V21"; do
    if [ ! -f "$f" ]; then
        echo "Error: missing preferences file: $f" >&2
        exit 1
    fi
done

if [ "$FORCE_DIFF" -eq 0 ] && command -v meld >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    meld "$V14" "$V21" &
else
    exec diff -u "$V14" "$V21"
fi
