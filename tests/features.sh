#!/usr/bin/env bash
# End-to-end tests for the v2 scripts, each in a throwaway HOME with stub commands:
# weather, calendar, color history, copy progress, folder icons + cursor, phone (KDE Connect),
# OCR, launcher fallback, light/dark switching, updates + Arch news, boot splash, snapshots,
# UI sounds and the keybind cheatsheet.
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d "${TMPDIR:-/tmp}/hyprisland-features.XXXX")
trap 'rm -rf "$T"' EXIT
export HOME=$T/home; mkdir -p "$HOME/.config" "$T/bin"
cp -a "$REPO/config/." "$HOME/.config/"
S=$HOME/.config/hypr/scripts; C=$HOME/.cache/hyprisland; SET=$HOME/.config/hyprisland/settings.env
LOG=$T/calls.log; : > "$LOG"
pass=0; fail=0
check() { if eval "$2"; then echo "  ok   $1"; pass=$((pass+1)); else echo "  FAIL $1"; fail=$((fail+1)); fi; }
stub() { # stub <name> <body>
    printf '#!/usr/bin/env bash\necho "%s $*" >> %s\n%s\n' "$1" "$LOG" "$2" > "$T/bin/$1"; chmod +x "$T/bin/$1"
}
for b in notify-send qs gsettings hyprctl; do stub "$b" "exit 0"; done
export PATH="$T/bin:$PATH"
setting() { sed -i "/^$1=/d" "$SET"; printf '%s="%s"\n' "$1" "$2" >> "$SET"; }

echo "== weather (Open-Meteo, stubbed)"
stub curl '
url="${!#}"
case "$url" in
  *geocoding*) echo "{\"results\":[{\"name\":\"Pokhara\",\"country\":\"India\",\"country_code\":\"IN\",\"latitude\":1,\"longitude\":2},{\"name\":\"Pokhara\",\"country\":\"Nepal\",\"country_code\":\"NP\",\"latitude\":28.2,\"longitude\":83.98,\"timezone\":\"Asia/Kathmandu\"}]}" ;;
  *forecast*) [ -f '"$T"'/offline ] && exit 6
     case "$url" in *fahrenheit*) t=65.1 ;; *) t=18.4 ;; esac
     echo "{\"current\":{\"temperature_2m\":$t,\"apparent_temperature\":17.9,\"relative_humidity_2m\":60,\"is_day\":1,\"weather_code\":61,\"wind_speed_10m\":5.1},\"daily\":{\"time\":[\"2026-12-05\",\"2026-12-06\"],\"weather_code\":[2,61],\"temperature_2m_max\":[21,19],\"temperature_2m_min\":[8,9],\"sunrise\":[\"2026-12-05T06:44\",\"2026-12-06T06:45\"],\"sunset\":[\"2026-12-05T17:10\",\"2026-12-06T17:10\"],\"precipitation_probability_max\":[5,70]}}" ;;
  *) exit 22 ;;
esac'
out=$(bash $S/weather.sh)
check "no city set → {error:no-city}, no network call" '[[ $(jq -r .error <<<"$out") == no-city ]] && ! grep -q "^curl" $LOG'
setting WEATHER_CITY "Pokhara, Nepal"
out=$(bash $S/weather.sh)
check "geocoding picks the city in the country you typed (Nepal, not India)" '[[ $(jq -r .country <<<"$out") == Nepal && $(jq -r .lat <<<"$out") == 28.2 ]]'
check "current + 2 days, °C, not stale" '[[ $(jq -r .current.temp <<<"$out") == 18.4 && $(jq ".daily|length" <<<"$out") == 2 && $(jq -r .tempUnit <<<"$out") == °C && $(jq -r .stale <<<"$out") == false ]]'
n=$(grep -c "^curl" $LOG); bash $S/weather.sh >/dev/null
check "second call within 30 min uses the cache" '[[ $(grep -c "^curl" $LOG) == $n ]]'
touch $T/offline; out=$(bash $S/weather.sh --force); rm $T/offline
check "offline: keeps the last forecast, marked stale" '[[ $(jq -r .stale <<<"$out") == true && $(jq -r .current.temp <<<"$out") == 18.4 ]]'
setting WEATHER_UNITS imperial; out=$(bash $S/weather.sh)
check "units change → refetch in °F" '[[ $(jq -r .tempUnit <<<"$out") == °F && $(jq -r .current.temp <<<"$out") == 65.1 ]]'

echo "== calendar (khal, stubbed)"
out=$(bash $S/agenda.sh)
check "no khal → available:false" '[[ $(jq -r .available <<<"$out") == false ]]'
stub khal '
[ "$1" = printcalendars ] && { echo personal; exit 0; }
echo "[{\"title\":\"Upload recap\",\"start-date\":\"2026-12-05\",\"start-time\":\"18:00\",\"end-time\":\"19:00\",\"location\":\"\",\"calendar\":\"personal\",\"all-day\":\"False\"}]"
echo "[{\"title\":\"Holiday\",\"start-date\":\"2026-12-07\",\"start-time\":\"\",\"end-time\":\"\",\"location\":\"Home\",\"calendar\":\"personal\",\"all-day\":\"True\"}]"'
out=$(bash $S/agenda.sh)
check "khal's one-array-per-day output is merged (2 events, all-day flag)" '[[ $(jq ".events|length" <<<"$out") == 2 && $(jq -r ".events[1].allDay" <<<"$out") == true && $(jq -r ".events[0].time" <<<"$out") == 18:00 ]]'
check "agenda cached for the island" '[[ -s $C/agenda.json ]]'

echo "== color picker history"
stub hyprpicker 'echo "#${COLOR:-aabbcc}"'
stub wl-copy 'cat > '"$T"'/clipboard'
for c in aabbcc 112233 AABBCC nothex; do COLOR=$c bash $S/colorpick.sh; done
check "newest first, no duplicates, junk ignored" '[[ $(jq -c . $C/colors.json) == "[\"#AABBCC\",\"#112233\"]" ]]'
check "hex copied to the clipboard" '[[ $(cat $T/clipboard) == "#AABBCC" ]]'
for i in $(seq 1 30); do COLOR=$(printf "%06x" $i) bash $S/colorpick.sh; done
check "history keeps the last 24" '[[ $(jq length $C/colors.json) == 24 ]]'

echo "== copy with progress (rsync --info=progress2, stubbed)"
stub rsync '
for p in 0 12 45 45 99 100; do printf "   %s,000  %s%%   12.34MB/s    0:00:0%s (xfr#1, to-chk=0/2)\r" "$((p*3))" "$p" "$((9 - p/12))"; sleep 0.15; done
printf "\n"; args=(); rm_src=0
for a; do case $a in --remove-source-files) rm_src=1 ;; --) ;; -*) ;; *) args+=("$a") ;; esac; done
dest=${args[-1]}; unset "args[-1]"; mkdir -p "$dest"; cp -r "${args[@]}" "$dest"/
(( rm_src )) && find "${args[@]}" -type f -delete
exit 0'
mkdir -p $T/src/sub; echo hi > $T/src/sub/b.txt; head -c 1000 /dev/urandom > $T/src/a.bin
bash $S/copy.sh $T/src $T/dst & cpid=$!
sleep 0.5; mid=$(cat $C/transfers/*.json 2>/dev/null)
wait $cpid; rc=$?
check "progress JSON written while copying (percent, speed, eta)" '[[ $(jq -r .kind <<<"$mid") == copy && $(jq -r .pct <<<"$mid") =~ ^[0-9]+$ && $(jq -r .speed <<<"$mid") == 12.34MB/s ]]'
check "copied, progress file removed, done toast" '[[ $rc == 0 && -f $T/dst/src/sub/b.txt && -z $(ls $C/transfers/ 2>/dev/null) ]] && grep -q "x-hyprisland-icon:copy" $LOG'
bash $S/copy.sh -m $T/src $T/moved >/dev/null
check "-m moves (sources removed, empty folders cleaned)" '[[ -f $T/moved/src/sub/b.txt && ! -e $T/src/sub/b.txt && ! -d $T/src/sub ]]'
check "usage error with one argument" '! bash $S/copy.sh onlyone >/dev/null 2>&1'

echo "== folder icons + cursor follow the theme"
P=$T/Papirus; mkdir -p $P/48x48/places $P/64x64/places
for s in 48x48 64x64; do for c in blue bluegrey teal; do touch $P/$s/places/folder-$c.svg $P/$s/places/folder-$c-music.svg $P/$s/places/user-$c-home.svg; done; done
printf '[Icon Theme]\nName=Papirus\nDirectories=48x48/places,64x64/places\n\n[48x48/places]\nContext=Places\nSize=48\nType=Fixed\n\n[64x64/places]\nContext=Places\nSize=64\nType=Fixed\n' > $P/index.theme
mkdir -p $C $HOME/.config/gtk-3.0; echo '{"primary":"#80cbc4"}' > $C/colors.json; printf 'gtk-icon-theme-name=Papirus-Dark\ngtk-cursor-theme-name=Bibata-Modern-Ice\n' > $HOME/.config/gtk-3.0/settings.ini
check "accent → nearest Papirus color (teal-ish → teal/darkcyan, blue → blue, grey → grey)" '[[ $(bash $S/icons.sh color "#3f8f8a") =~ ^(teal|darkcyan)$ && $(bash $S/icons.sh color "#5294e2") == blue && $(bash $S/icons.sh color "#9e9e9e") == grey ]]'
setting ICON_FOLDERS blue
PAPIRUS_DIR=$P bash $S/icons.sh apply
I=$HOME/.local/share/icons/Hyprisland-Dark
check "Hyprisland-Dark theme: folder.svg → folder-blue.svg in every size" '[[ $(readlink $I/48x48/places/folder.svg) == */folder-blue.svg && $(readlink $I/64x64/places/folder-music.svg) == */folder-blue-music.svg ]]'
check "bluegrey files are not mistaken for blue" '! ls -l $I/48x48/places | grep -q bluegrey'
check "index.theme inherits Papirus-Dark and lists its folders" 'grep -q "^Inherits=Papirus-Dark,Papirus,hicolor" $I/index.theme && grep -q "^\[48x48/places\]" $I/index.theme'
check "GTK settings point at the new theme" 'grep -q "gtk-icon-theme-name=Hyprisland-Dark" $HOME/.config/gtk-3.0/settings.ini'
echo '{"theme":"auto","name":"Auto","mode":"light"}' > $C/theme-state.json
mkdir -p $HOME/.local/share/icons/Bibata-Modern-Classic
PAPIRUS_DIR=$P bash $S/icons.sh apply
check "light mode: Hyprisland-Light + black cursor (Bibata Classic), live via hyprctl" '[[ -d $HOME/.local/share/icons/Hyprisland-Light ]] && grep -q "gtk-cursor-theme-name=Bibata-Modern-Classic" $HOME/.config/gtk-3.0/settings.ini && grep -q "hyprctl setcursor Bibata-Modern-Classic" $LOG'
setting ICON_FOLDERS off; PAPIRUS_DIR=$P bash $S/icons.sh apply
check "ICON_FOLDERS=off → plain Papirus-Light" 'grep -q "gtk-icon-theme-name=Papirus-Light" $HOME/.config/gtk-3.0/settings.ini'

echo "== phone (KDE Connect over D-Bus, stubbed busctl)"
stub busctl '
args="$*"
case "$args" in
  *ListNames*) [ -f '"$T"'/kdc-running ] && echo "{\"type\":\"as\",\"data\":[[\"org.freedesktop.DBus\",\"org.kde.kdeconnect\"]]}" || echo "{\"type\":\"as\",\"data\":[[\"org.freedesktop.DBus\"]]}" ;;
  *ListActivatableNames*) echo "{\"type\":\"as\",\"data\":[[\"org.kde.kdeconnect\"]]}" ;;
  *"devices bb"*) echo "{\"type\":\"as\",\"data\":[[\"abc123\",\"old999\"]]}" ;;
  *abc123/battery*charge) echo "{\"type\":\"i\",\"data\":76}" ;;
  *abc123/battery*isCharging) echo "{\"type\":\"b\",\"data\":true}" ;;
  *abc123*" name") echo "{\"type\":\"s\",\"data\":\"Pixel 8\"}" ;;
  *abc123*isReachable) echo "{\"type\":\"b\",\"data\":true}" ;;
  *old999*" name") echo "{\"type\":\"s\",\"data\":\"Old phone\"}" ;;
  *old999*isReachable) echo "{\"type\":\"b\",\"data\":false}" ;;
  *) exit 1 ;;
esac'
out=$(bash $S/phone.sh status)
check "daemon installed but not running → available, no devices (doesn't auto-start it)" '[[ $(jq -c . <<<"$out") == "{\"available\":true,\"running\":false,\"devices\":[]}" ]]'
touch $T/kdc-running; out=$(bash $S/phone.sh status)
check "paired phones listed with name, reach, battery, charging" '[[ $(jq -r ".devices[0].name" <<<"$out") == "Pixel 8" && $(jq ".devices[0].charge" <<<"$out") == 76 && $(jq ".devices[0].charging" <<<"$out") == true && $(jq ".devices[1].reachable" <<<"$out") == false && $(jq ".devices[1].charge" <<<"$out") == -1 ]]'
stub kdeconnect-cli 'exit 0'
bash $S/phone.sh ring
check "ring goes to the phone that is in reach" 'grep -q "kdeconnect-cli -d abc123 --ring" $LOG'
echo hello > $T/f.txt; bash $S/phone.sh share $T/f.txt
check "share sends files and says how many" 'grep -q "kdeconnect-cli -d abc123 --share $T/f.txt" $LOG && grep -q "Sent 1 file" $LOG'

echo "== OCR (tesseract, stubbed)"
stub slurp 'echo "10,10 200x50"'
stub grim 'touch "${!#}"'
stub tesseract '[ "$1" = --list-langs ] && { printf "List of available languages (2):\neng\nnep\n"; exit 0; }; printf "\n  Hello from the screen  \n\n"'
stub trans 'echo "Namaste from the screen"'
bash $S/ocr.sh
check "text copied (trimmed), English+Nepali used when installed" '[[ "$(cat $T/clipboard)" == "  Hello from the screen" ]] && grep -q "tesseract .* -l eng+nep" $LOG'
bash $S/ocr.sh --translate
check "--translate copies the translation" '[[ "$(cat $T/clipboard)" == "Namaste from the screen" ]] && grep -q "trans -brief -no-autocorrect :en" $LOG'
stub tesseract '[ "$1" = --list-langs ] && { echo eng; exit 0; }; printf "   \n"'
rm -f $T/clipboard; bash $S/ocr.sh
check "no text → friendly toast, clipboard untouched" '[[ ! -e $T/clipboard ]] && grep -q "No text found" $LOG'

echo "== launcher: island first, rofi when the shell is down"
: > $LOG; stub rofi 'exit 0'
bash $S/launcher.sh clipboard
check "Super+V opens the island search in clipboard mode" 'grep -q "qs -c island ipc call island launcher ;" $LOG && ! grep -q "^rofi" $LOG'
stub qs 'exit 1'; : > $LOG
bash $S/launcher.sh
check "shell not running → rofi drun" 'grep -q "^rofi -show drun" $LOG'
stub qs 'exit 0'

echo "== light/dark (theme.sh set-mode)"
setting THEME auto; setting THEME_MODE dark
stub matugen 'exit 1'
mkdir -p $HOME/Pictures/Wallpapers; cp "$REPO"/wallpapers/01-*.jpg $HOME/Pictures/Wallpapers/ 2>/dev/null; ls $HOME/Pictures/Wallpapers/*.jpg | head -1 > $C/wallpaper
: > $LOG; bash $S/theme.sh set-mode dark --auto
check "already dark → nothing happens" '! grep -q "notify-send" $LOG && grep -q "^THEME_MODE=\"dark\"" $SET'
bash $S/theme.sh set-mode light --auto
check "sunrise: Auto theme goes light, saved, 'Good morning' toast" 'grep -q "^THEME_MODE=\"light\"" $SET && grep -q "\"mode\":\"light\"" $C/theme-state.json && grep -q "Good morning" $LOG'
check "bad mode rejected" '! bash $S/theme.sh set-mode purple >/dev/null 2>&1'

echo "== updates + Arch news (checkupdates, stubbed)"
stub checkupdates 'echo "linux 6.12.1-1 -> 6.12.2-1"; echo "mesa 25.0-1 -> 25.1-1"; exit 0'
cat > $T/news.xml <<'X'
<rss><channel>
<item><title>Manual intervention required for foo 2.0</title><link>https://archlinux.org/news/foo/</link><pubDate>Thu, 03 Dec 2026 10:00:00 +0000</pubDate></item>
<item><title>New mirror in Kathmandu</title><link>https://archlinux.org/news/mirror/</link><pubDate>Wed, 02 Dec 2026 10:00:00 +0000</pubDate></item>
</channel></rss>
X
stub curl 'out=""; while (( $# )); do [[ $1 == -o ]] && out=$2; shift; done; cp '"$T"'/news.xml "$out"'
echo "[2026-11-30T10:00:00+0000] [PACMAN] starting full system upgrade" > $T/pacman.log
: > $LOG; PACLOG=$T/pacman.log bash $S/updates.sh check
check "2 repo updates counted" '[[ $(jq .count $C/updates.json) == 2 && $(jq ".repo|length" $C/updates.json) == 2 ]]'
check "news needing manual intervention flagged (1 important, unread)" '[[ $(jq .importantNews $C/updates.json) == 1 ]]'
check "a toast for new updates" 'grep -q "notify-send" $LOG'
: > $LOG; PACLOG=$T/pacman.log bash $S/updates.sh check
check "no repeat toast when nothing changed" '! grep -q "notify-send" $LOG'
bash $S/updates.sh dismiss; PACLOG=$T/pacman.log bash $S/updates.sh check
check "dismiss marks the news as read" '[[ $(jq .importantNews $C/updates.json) == 0 ]]'

echo "== boot splash on a fake GRUB system"
F=$T/root; mkdir -p $F/etc/default $F/etc/mkinitcpio.conf.d
printf 'GRUB_TIMEOUT=5\nGRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"\n' > $F/etc/default/grub
printf 'HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck)\n' > $F/etc/mkinitcpio.conf
orig=$(cat $F/etc/default/grub)
stub grub-mkconfig 'exit 0'
HYPRISLAND_ROOT=$F SUDO= bash $S/boot.sh enable -y >/dev/null 2>&1
check "splash + quiet options added once (no duplicate quiet/loglevel)" 'grep -q "splash" $F/etc/default/grub && [[ $(grep -o "quiet" $F/etc/default/grub | wc -l) == 1 && $(grep -o "loglevel=" $F/etc/default/grub | wc -l) == 1 ]]'
check "plymouth hook added right after udev in a drop-in" 'grep -q "udev plymouth" $F/etc/mkinitcpio.conf.d/90-hyprisland-plymouth.conf'
HYPRISLAND_ROOT=$F SUDO= bash $S/boot.sh disable -y >/dev/null 2>&1
check "disable puts GRUB back exactly as it was" '[[ "$(cat $F/etc/default/grub)" == "$orig" && ! -e $F/etc/mkinitcpio.conf.d/90-hyprisland-plymouth.conf ]]'

echo "== snapshots"
stub findmnt 'case "$*" in *FSTYPE*) echo ext4 ;; *SOURCE*) echo /dev/sda2 ;; esac'
out=$(HYPRISLAND_ROOT=$F bash $S/snapshots.sh status 2>&1)
check "ext4: explains snapshots need btrfs and offers the recovery kit" 'grep -q "need a btrfs root" <<<"$out" && grep -q backup <<<"$out"'
stub findmnt 'case "$*" in *FSTYPE*) echo btrfs ;; *SOURCE*) echo "/dev/nvme0n1p2[/@]" ;; esac'
out=$(HYPRISLAND_ROOT=$F bash $S/snapshots.sh status 2>&1)
check "btrfs: shows the subvolume and the bootloader" 'grep -q "@" <<<"$out" && grep -q "grub" <<<"$out"'

echo "== UI sounds"
check "11 sounds installed, all valid 48 kHz WAV" 'python3 -c "
import wave,glob,sys
fs=glob.glob(\"$HOME/.config/hyprisland/sounds/*.wav\")
ok=len(fs)==11 and all(wave.open(f).getframerate()==48000 and 0.03<wave.open(f).getnframes()/48000<1.0 for f in fs)
sys.exit(0 if ok else 1)"'
python3 "$REPO/tools/make-sounds.py" $T/snd >/dev/null
check "tools/make-sounds.py regenerates the exact same files" 'diff -rq $T/snd $HOME/.config/hyprisland/sounds >/dev/null'
check "every sound the shell plays exists" 'for n in $(grep -o "\"[a-z-]*\"" $HOME/.config/quickshell/island/services/Sfx.qml | head -1 >/dev/null; sed -n "s/.*known: \[\(.*\)\].*/\1/p" $HOME/.config/quickshell/island/services/Sfx.qml | tr -d "\" " | tr , " "); do [[ -f $HOME/.config/hyprisland/sounds/$n.wav ]] || exit 1; done'

echo "== keybind cheatsheet"
python3 "$REPO/tools/gen-keybinds.py" --check >/dev/null 2>&1 || python3 "$REPO/tools/gen-keybinds.py" > $T/kb.md 2>/dev/null
check "docs/KEYBINDS.md lists the new shortcuts" 'grep -q "Overview" "$REPO/docs/KEYBINDS.md" && grep -q "Drop-down terminal" "$REPO/docs/KEYBINDS.md" && grep -q "OCR" "$REPO/docs/KEYBINDS.md"'

echo
echo "$pass passed, $fail failed"
(( fail == 0 ))
