#!/bin/bash
set -euo pipefail

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
RES_DIR="$REPO_ROOT/app/src/main/res"
DRY_RUN=0

usage() {
    echo "Usage: $(basename -- "$0") [-n|--dry-run] [[OLD_YEAR] NEW_YEAR]" >&2
    echo "  Updates the ending year in <string name=\"app_copyright\" ...> entries." >&2
    echo "  Defaults to updating any 4-digit end year to the current year ($(date +%Y))." >&2
    exit 2
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            ;;
        --)
            shift
            break
            ;;
        -*)
            usage
            ;;
        *)
            break
            ;;
    esac
done

OLD_YEAR=""
case "$#" in
    0)
        NEW_YEAR=$(date +%Y)
        ;;
    1)
        NEW_YEAR="$1"
        ;;
    2)
        OLD_YEAR="$1"
        NEW_YEAR="$2"
        ;;
    *)
        usage
        ;;
esac

if [ -n "$OLD_YEAR" ] && ! [[ "$OLD_YEAR" =~ ^[0-9]{4}$ ]]; then
    echo "Error: OLD_YEAR must be a 4-digit year (got '$OLD_YEAR')." >&2
    exit 2
fi
if ! [[ "$NEW_YEAR" =~ ^[0-9]{4}$ ]]; then
    echo "Error: NEW_YEAR must be a 4-digit year (got '$NEW_YEAR')." >&2
    exit 2
fi

if [ ! -d "$RES_DIR" ]; then
    echo "Error: resource directory not found: $RES_DIR" >&2
    exit 1
fi

EN_DASH="–"
if [ -n "$OLD_YEAR" ]; then
    YEAR_PATTERN="$OLD_YEAR"
else
    YEAR_PATTERN="[0-9]{4}"
fi

UPDATED=0
while IFS= read -r -d '' file; do
    tmp_file=$(mktemp "${file}.XXXXXX")
    sed -E "/<string name=\"app_copyright\"/s/(-|${EN_DASH})${YEAR_PATTERN}/${EN_DASH}${NEW_YEAR}/g" "$file" > "$tmp_file"
    if ! cmp -s "$file" "$tmp_file"; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "Would update: $file"
            diff -u "$file" "$tmp_file" || true
            rm -f "$tmp_file"
        else
            mv -- "$tmp_file" "$file"
            echo "Updated: $file"
        fi
        UPDATED=$((UPDATED + 1))
    else
        rm -f "$tmp_file"
    fi
done < <(grep -RIlZ '<string name="app_copyright"' "$RES_DIR" || true)

if [ "$UPDATED" -eq 0 ]; then
    echo "No app_copyright entries needed updating."
fi


#grep -RIl "\<string name=\"setting_import" app/src/main/res | xargs sed -i -e '/setting_import/a\
#\ \ <string name="setting_backup">Backup</string>'
#grep -RIl "\<string name=\"setting_import" app/src/main/res | xargs sed -i -e '/setting_import/a\
#\ \ <string name="setting_options">Options</string>'
#grep -RIl "\<string name=\"setting_import" app/src/main/res | xargs sed -i -e '/setting_import/a\
#\ \ <string name="setting_defaults">Defaults</string>'

#grep -RIl "\<string name=\"summary_national_roaming" app/src/main/res | xargs sed -i -e '/summary_national_roaming/d'
#grep -RIl "\<string name=\"summary_metered" app/src/main/res | xargs sed -i -e '/summary_metered/a\
#\ \ <string name="summary_national_roaming">Do not apply the roaming rules when the SIM and mobile network country are the same</string>'

#grep -RIl "\<string name=\"setting_screen_wifi" app/src/main/res | xargs sed -i -e 's/xxx/yyy/g'
