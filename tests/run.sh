#!/usr/bin/env bash
# Runs every check that works without a running Hyprland session.
#   tests/run.sh            all checks
#   tests/run.sh --quick    skip the end-to-end script test
# Needs: bash, node, python3, jq, ImageMagick. Optional: luac (Lua 5.4), Symbols Nerd Font.
set -u
cd "$(dirname "$0")/.."
ROOT=$PWD
fail=0
step() { printf '\n\033[1;36m== %s\033[0m\n' "$1"; }
run()  { if "$@"; then :; else fail=$((fail + 1)); fi; }

step "Shell scripts: syntax"
bad=0
for f in install.sh config/hypr/scripts/*.sh tests/*.sh system/bin/*; do
    bash -n "$f" || { echo "  FAIL $f"; bad=1; }
done
python3 -m py_compile config/hypr/scripts/*.py tools/*.py tests/*.py && echo "  ok   python scripts compile" || bad=1
(( bad )) && fail=$((fail + 1)) || echo "  ok   all shell scripts parse"

step "Hyprland Lua config: syntax"
lua_files=(config/hypr/hyprland.lua config/hypr/modules/*.lua config/hypr/hosts/*.lua)
if command -v luac5.4 >/dev/null || command -v luac >/dev/null; then
    LUAC=$(command -v luac5.4 || command -v luac)
    run "$LUAC" -p "${lua_files[@]}" && echo "  ok   luac -p (${#lua_files[@]} files)"
else
    run python3 tests/luacheck.py "${lua_files[@]}"
fi

step "Package lists match what doctor.sh checks"
run python3 tests/packages.py

step "Fonts and lock screen"
run python3 tests/fonts.py
run python3 tests/lockscreen.py

step "Quickshell QML: lint against Quickshell 0.3.0, 0.3.1 and master"
for api in tests/qml/api/*.json; do
    echo "  -- $(basename "$api" .json)"
    run node tests/qml/qmllint.js "$ROOT/config/quickshell/island" "$api"
done

step "QML logic: unit tests"
run node tests/unit.js

step "Motion: one spring table for Hyprland, the shell and motion.json"
run python3 tests/motion.py

step "Keybind cheatsheet is up to date"
run python3 tools/gen-keybinds.py --check

step "Icons: every glyph exists in Symbols Nerd Font"
FONT=${NERD_SYMBOLS_FONT:-}
[[ -z $FONT ]] && FONT=$(fc-match -f '%{file}' 'Symbols Nerd Font' 2>/dev/null)
if [[ -f $FONT && $FONT == *ymbols* ]]; then
    run python3 tests/glyphs.py "$FONT" config/quickshell/island/services/Theme.qml
else
    echo "  skip (Symbols Nerd Font not found; set NERD_SYMBOLS_FONT=/path/to/SymbolsNerdFont-Regular.ttf)"
fi

if [[ ${1:-} != --quick ]]; then
    step "Theme + wallpaper scripts: end-to-end (fake 2-monitor PC)"
    run bash tests/e2e.sh
    step "v2 features: end-to-end (weather, calendar, phone, OCR, copy, icons, updates, boot, snapshots, sounds)"
    run bash tests/features.sh
fi

echo
if (( fail )); then printf '\033[1;31m%d check group(s) failed\033[0m\n' "$fail"; exit 1; fi
printf '\033[1;32mall checks passed\033[0m\n'
