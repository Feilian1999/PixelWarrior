#!/bin/sh
# Default verification does not open any windows. Override GODOT to use a
# different installation and FPS to exercise other rendering cadences.
set -eu
cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
    GODOT=/Applications/Godot.app/Contents/MacOS/Godot
    if [ ! -x "$GODOT" ]; then
        GODOT=godot
    fi
fi
logs=$(mktemp -d "${TMPDIR:-/tmp}/PixelWarrior.XXXXXX")
printf 'Logs in %s\n' "$logs"
"$GODOT" --headless --path . --log-file "$logs/import.log" --import
if grep -Eq 'SCRIPT ERROR:|Failed to load script' "$logs/import.log"; then
    exit 1
fi
for suite in slice trials routes hearts touch finale; do
    printf '\n[%s]\n' "$suite"
    "$GODOT" --headless --path . --log-file "$logs/$suite.log" --fixed-fps "${FPS:-60}" \
        --quit-after 145000 "res://tests/${suite}_test.tscn"
    case "$suite" in
        slice) result="ALL CHECKS PASSED" ;;
        trials) result="ALL TRIALS PASSED" ;;
        routes) result="ALL ROUTES PASSED" ;;
        hearts) result="ALL HEARTS PASSED" ;;
        touch) result="ALL TOUCH PASSED" ;;
        finale) result="ALL FINALE PASSED" ;;
    esac
    if ! grep -Fq "$result" "$logs/$suite.log" || grep -Eq 'SCRIPT ERROR:|  FAIL ' "$logs/$suite.log"; then
        echo "Check $logs/$suite.log" >&2
        exit 1
    fi
done
