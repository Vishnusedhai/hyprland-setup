#!/usr/bin/env bash
# Seamless boot: a Plymouth splash instead of scrolling text, then the login screen.
#   boot.sh status     what is set up
#   boot.sh enable     add the splash + quiet kernel options (asks first; needs sudo)
#   boot.sh disable    put everything back exactly as it was
# It only adds a mkinitcpio drop-in and kernel options it records; the boot menu stays visible
# (so snapshots can still be picked) and fsck stays in the boot process.
source "$(dirname "$0")/common.sh"
R="${HYPRISLAND_ROOT:-}"
STATE_DIR="$R/var/lib/hyprisland"
STATE="$STATE_DIR/boot.state"
DROPIN="$R/etc/mkinitcpio.conf.d/90-hyprisland-plymouth.conf"
TOKENS=(quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=auto vt.global_cursor_default=0 systemd.tty.term.console=dumb)
THEME="${PLYMOUTH_THEME:-bgrt}"      # your PC/laptop maker's logo with a spinner (spinner if there's no logo)
B=$'\e[1m'; N=$'\e[0m'; G=$'\e[32m'; Y=$'\e[33m'; RD=$'\e[31m'
SUDO=${SUDO-sudo}

bootloader() {
    if [[ -f $R/etc/default/grub ]]; then echo grub
    elif [[ -f $R/etc/kernel/cmdline ]]; then echo uki
    elif compgen -G "$R/etc/limine-entry-tool.d" >/dev/null || [[ -f $R/etc/default/limine ]]; then echo limine
    elif compgen -G "$R/boot/loader/entries/*.conf" >/dev/null; then echo systemd-boot
    else echo unknown; fi
}

# "a b c" + tokens → only the missing tokens appended (prints the new line)
add_tokens() {
    local line=$1 t out=$1
    for t in "${TOKENS[@]}"; do
        [[ " $line " == *" $t "* || " $line " == *" ${t%%=*}="* ]] || out="$out $t"
    done
    echo "${out# }"
}
remove_tokens() {   # removes exactly the tokens recorded in the state file
    local line=" $1 " t
    for t in $2; do line=${line// $t / }; done
    line=$(echo "$line" | tr -s ' '); echo "${line# }" | sed 's/ $//'
}

# current HOOKS (mkinitcpio.conf + drop-ins, the way mkinitcpio reads them) → with plymouth after udev/systemd
hooks_with_plymouth() {
    local hooks
    hooks=$(bash -c 'HOOKS=(); source "$1" 2>/dev/null; for f in "$2"/*.conf; do [[ -f $f && $f != "$3" ]] && source "$f"; done; echo "${HOOKS[*]}"' _ \
        "$R/etc/mkinitcpio.conf" "$R/etc/mkinitcpio.conf.d" "$DROPIN")
    [[ " $hooks " == *" plymouth "* ]] && { echo "$hooks"; return; }
    local out="" h done=0
    for h in $hooks; do
        out="$out $h"
        if (( !done )) && [[ $h == udev || $h == systemd ]]; then out="$out plymouth"; done=1; fi
    done
    (( done )) || out="$out plymouth"
    echo "${out# }"
}

keymap_warning() {
    # Plymouth copies vconsole.conf into the boot image: a non-Latin first keymap can make a
    # disk-encryption password impossible to type at the splash
    local km; km=$(sed -n 's/^KEYMAP=//p' "$R/etc/vconsole.conf" 2>/dev/null | tr -d '"')
    if grep -qE '\b(encrypt|sd-encrypt)\b' <<<"$(hooks_with_plymouth)" && [[ -n $km && ! $km =~ ^(us|uk|gb|de|fr|es|it|pt|br|dvorak|colemak) ]]; then
        echo "${Y}Your console keymap is '$km' and the disk is encrypted: keep a Latin layout (us) first in /etc/vconsole.conf,${N}"
        echo "${Y}or the password may be impossible to type at the boot splash.${N}"
        return 1
    fi
}

status() {
    echo "${B}Bootloader:${N} $(bootloader)"
    [[ -f $DROPIN ]] && echo "${B}Splash:${N}     ${G}on${N} (theme: $(plymouth-set-default-theme 2>/dev/null || echo "$THEME"))" || echo "${B}Splash:${N}     off  →  $(basename "$0") enable"
    [[ -f $STATE ]] && echo "${B}Added:${N}      $(sed -n 's/^tokens //p' "$STATE")"
}

edit_cmdline() {   # <bootloader> <add|remove> [recorded tokens]
    local bl=$1 mode=$2 rec=${3:-} f
    case $bl in
        grub)
            f="$R/etc/default/grub"
            local cur new
            cur=$(sed -n 's/^GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"/\1/p' "$f")
            if [[ $mode == add ]]; then new=$(add_tokens "$cur"); else new=$(remove_tokens "$cur" "$rec"); fi
            $SUDO sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$new\"|" "$f"
            [[ -z $R ]] && $SUDO grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 ;;
        uki)
            f="$R/etc/kernel/cmdline"
            if [[ $mode == add ]]; then add_tokens "$(cat "$f")" | $SUDO tee "$f.new" >/dev/null
            else remove_tokens "$(cat "$f")" "$rec" | $SUDO tee "$f.new" >/dev/null; fi
            $SUDO mv "$f.new" "$f" ;;
        systemd-boot)
            for f in "$R"/boot/loader/entries/*.conf; do
                local cur new
                cur=$(sed -n 's/^options[[:space:]]\+//p' "$f")
                if [[ $mode == add ]]; then new=$(add_tokens "$cur"); else new=$(remove_tokens "$cur" "$rec"); fi
                $SUDO sed -i "s|^options[[:space:]].*|options $new|" "$f"
            done ;;
        limine)
            f="$R/etc/limine-entry-tool.d/90-hyprisland.conf"
            if [[ $mode == add ]]; then
                $SUDO mkdir -p "$(dirname "$f")"
                echo "KERNEL_CMDLINE[default]+=\" $(add_tokens "")\"" | $SUDO tee "$f" >/dev/null
            else $SUDO rm -f "$f"; fi ;;
        *) echo "${Y}Unknown bootloader: add these kernel options yourself:${N} ${TOKENS[*]}"; return 1 ;;
    esac
}

enable() {
    local bl; bl=$(bootloader)
    echo "This adds a boot splash ($THEME) and quiet boot options for ${B}$bl${N}."
    echo "You can undo it any time with: $(basename "$0") disable"
    keymap_warning || true
    [[ ${1:-} == -y ]] || { read -rp "Continue? [y/N] " a; [[ $a =~ ^[Yy] ]] || return 1; }
    [[ -z $R ]] && { $SUDO pacman -S --needed --noconfirm plymouth || return 1; }

    # record what is added, before adding it, so disable can undo exactly that
    local added=() t cur=""
    case $bl in
        grub) cur=$(sed -n 's/^GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"/\1/p' "$R/etc/default/grub") ;;
        uki)  cur=$(cat "$R/etc/kernel/cmdline") ;;
        systemd-boot) cur=$(sed -n 's/^options[[:space:]]\+//p' "$(compgen -G "$R/boot/loader/entries/*.conf" | head -1)") ;;
    esac
    for t in "${TOKENS[@]}"; do [[ " $cur " == *" $t "* || " $cur " == *" ${t%%=*}="* ]] || added+=("$t"); done
    $SUDO mkdir -p "$STATE_DIR" "$(dirname "$DROPIN")"
    printf 'bootloader %s\ntokens %s\n' "$bl" "${added[*]}" | $SUDO tee "$STATE" >/dev/null

    echo "HOOKS=($(hooks_with_plymouth))" | $SUDO tee "$DROPIN" >/dev/null
    edit_cmdline "$bl" add || return 1
    if [[ -z $R ]]; then
        $SUDO plymouth-set-default-theme "$THEME" 2>/dev/null || $SUDO plymouth-set-default-theme spinner
        $SUDO mkinitcpio -P >/dev/null || { echo "${RD}mkinitcpio failed; undoing.${N}"; disable -y; return 1; }
    fi
    echo "${G}✓ Boot splash on.${N} It shows from the next boot."
}

disable() {
    [[ -f $STATE ]] || { echo "Nothing to undo."; return 0; }
    [[ ${1:-} == -y ]] || { read -rp "Remove the boot splash and quiet options? [y/N] " a; [[ $a =~ ^[Yy] ]] || return 1; }
    local bl rec
    bl=$(sed -n 's/^bootloader //p' "$STATE"); rec=$(sed -n 's/^tokens //p' "$STATE")
    edit_cmdline "$bl" remove "$rec"
    $SUDO rm -f "$DROPIN" "$STATE"
    [[ -z $R ]] && $SUDO mkinitcpio -P >/dev/null
    echo "${G}✓ Boot is back to how it was.${N}"
}

case ${1:-status} in
    status)  status ;;
    enable)  enable "${2:-}" ;;
    disable) disable "${2:-}" ;;
    *) sed -n '2,6p' "$0"; exit 1 ;;
esac
