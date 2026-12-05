#!/usr/bin/env bash
# ocr.sh [--translate] [--lang LANGS]   Select an area → its text is copied (Super+Shift+X).
#   --translate   also translate it (translate-shell) into TRANSLATE_TO (default: en)
#   OCR_LANGS     tesseract languages, default "eng" (+nep if installed). e.g. OCR_LANGS="eng+nep+hin"
source "$(dirname "$0")/common.sh"
translate=0; langs="${OCR_LANGS:-}"
while (( $# )); do
    case $1 in
        --translate) translate=1 ;;
        --lang) langs="$2"; shift ;;
        *) echo "usage: ocr.sh [--translate] [--lang eng+nep]"; exit 1 ;;
    esac
    shift
done
for c in tesseract grim slurp wl-copy; do
    command -v "$c" >/dev/null || { notify "Copy text" "$c isn't installed. Run: doctor.sh --fix" dialog-error; exit 1; }
done
if [[ -z $langs ]]; then
    have=$(tesseract --list-langs 2>/dev/null | tail -n +2)
    langs=eng
    grep -qx nep <<<"$have" && langs+="+nep"
fi

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
# freeze the screen while selecting (menus stay put), like screenshot.sh
command -v hyprpicker >/dev/null && { hyprpicker -r -z >/dev/null 2>&1 & freeze=$!; sleep 0.12; }
geom=$(slurp -d 2>/dev/null)
[[ -n ${freeze:-} ]] && kill "$freeze" 2>/dev/null
[[ -n $geom ]] || exit 0

grim -g "$geom" -s 2 "$TMP/shot.png" 2>/dev/null || grim -g "$geom" "$TMP/shot.png" || { notify "Copy text" "Couldn't capture the screen" dialog-error; exit 1; }
# small text reads much better upscaled + grey
[[ -n $MAGICK ]] && "$MAGICK" "$TMP/shot.png" -colorspace Gray -resize '200%<' "$TMP/shot.png" 2>/dev/null
text=$(tesseract "$TMP/shot.png" - -l "$langs" --oem 1 --psm 6 --dpi 300 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d' | tac | sed -e '/./,$!d' | tac)

if [[ -z ${text//[[:space:]]/} ]]; then
    notify "Copy text" "No text found in that area" ocr error
    exit 0
fi

if (( translate )); then
    if command -v trans >/dev/null; then
        out=$(trans -brief -no-autocorrect ":${TRANSLATE_TO:-en}" "$text" 2>/dev/null)
        [[ -n $out ]] && text="$out" || notify "Translate" "Offline? Copied the original text instead" translate error
    else
        notify "Translate" "translate-shell isn't installed (copied the text)" translate error
    fi
fi
printf '%s' "$text" | wl-copy
preview=$(tr '\n' ' ' <<<"$text" | cut -c1-90)
notify "$( (( translate )) && echo "Translated + copied" || echo "Text copied")" "$preview" "$( (( translate )) && echo translate || echo ocr)" ok
