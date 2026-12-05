#!/usr/bin/env bash
# System snapshots: a btrfs snapshot before and after every update, bootable from the boot menu when the
# bootloader supports it, so a bad update or a power cut in the middle of one is a reboot away from fixed.
#   snapshots.sh status          what is set up (root filesystem, bootloader, snapper, last snapshots)
#   snapshots.sh setup           set it up (asks first; needs sudo). Root must be btrfs.
#   snapshots.sh create [text]   take a snapshot now
#   snapshots.sh list            list snapshots
#   snapshots.sh backup          ext4 (or any) root: save package lists + /etc to ~/hyprisland-recovery
#   snapshots.sh undo            remove only what `setup` added (snapshots are kept)
# It never rolls back on its own, never changes the bootloader, subvolumes or fstab.
source "$(dirname "$0")/common.sh"
R="${HYPRISLAND_ROOT:-}"                       # tests point this at a fake filesystem tree
STATE_DIR="$R/var/lib/hyprisland"
STATE="$STATE_DIR/snapshots.state"
B=$'\e[1m'; N=$'\e[0m'; G=$'\e[32m'; Y=$'\e[33m'; RD=$'\e[31m'

root_fs()     { findmnt -no FSTYPE / 2>/dev/null; }
root_subvol() { findmnt -no SOURCE / 2>/dev/null | sed -n 's/.*\[\(.*\)\]/\1/p'; }
booted_from_snapshot() { grep -q '/\.snapshots/[0-9]*/snapshot' "$R/proc/cmdline" 2>/dev/null; }
bootloader() {
    if [[ -f $R/boot/grub/grub.cfg || -f $R/etc/default/grub ]]; then echo grub
    elif compgen -G "$R/boot/limine.conf" >/dev/null || compgen -G "$R/boot/limine/limine.conf" >/dev/null \
        || compgen -G "$R/efi/limine/limine.conf" >/dev/null || compgen -G "$R/boot/EFI/limine/limine.conf" >/dev/null; then echo limine
    elif [[ -d $R/boot/loader/entries || -d $R/efi/loader/entries ]]; then echo systemd-boot
    else echo unknown; fi
}
has_config() { sudo -n snapper --csvout list-configs 2>/dev/null | grep -q '^root,' || [[ -f $R/etc/snapper/configs/root ]]; }
aur() { command -v yay || command -v paru; }

status() {
    local fs; fs=$(root_fs)
    echo "${B}Root filesystem:${N} ${fs:-unknown}$( [[ $fs == btrfs ]] && echo "  (subvolume ${G}$(root_subvol)${N})")"
    echo "${B}Bootloader:${N}      $(bootloader)"
    if booted_from_snapshot; then echo "${Y}You are running from a snapshot.${N} If it works, roll back with: sudo snapper rollback && reboot"; fi
    if [[ $fs != btrfs ]]; then
        echo "${Y}Snapshots need a btrfs root.${N} Use '$(basename "$0") backup' to save a recovery kit instead."
        return 0
    fi
    if has_config; then
        echo "${B}Snapper:${N}         ${G}on${N}"
        pacman -Qq snap-pac >/dev/null 2>&1 && echo "${B}Before updates:${N}  ${G}automatic (snap-pac)${N}" || echo "${B}Before updates:${N}  ${Y}not automatic${N} (install snap-pac)"
        case $(bootloader) in
            grub)   systemctl is-enabled --quiet grub-btrfsd 2>/dev/null && echo "${B}Boot menu:${N}       ${G}snapshots listed (grub-btrfs)${N}" || echo "${B}Boot menu:${N}       ${Y}not listed${N}" ;;
            limine) systemctl is-enabled --quiet limine-snapper-sync 2>/dev/null && echo "${B}Boot menu:${N}       ${G}snapshots listed (limine-snapper-sync)${N}" || echo "${B}Boot menu:${N}       ${Y}not listed${N}" ;;
            *)      echo "${B}Boot menu:${N}       not supported by this bootloader (restore from a live USB, see README)" ;;
        esac
        echo; sudo -n snapper -c root list 2>/dev/null | tail -n 6 || echo "(run with sudo to list snapshots)"
    else
        echo "${B}Snapper:${N}         ${Y}not set up${N}  →  $(basename "$0") setup"
    fi
}

record() { sudo mkdir -p "$STATE_DIR"; echo "$1" | sudo tee -a "$STATE" >/dev/null; }

setup() {
    [[ $(root_fs) == btrfs ]] || { echo "${RD}Root is $(root_fs), not btrfs.${N} Snapshots are not possible; run '$0 backup' for a recovery kit."; return 1; }
    booted_from_snapshot && { echo "${RD}You are booted into a snapshot. Set up snapshots from your normal system.${N}"; return 1; }
    local sub; sub=$(root_subvol)
    [[ -n $sub && $sub != / ]] || { echo "${RD}Root is the top-level btrfs volume (no @ subvolume).${N} Snapper rollback needs a subvolume layout; not changing anything."; return 1; }
    local bl; bl=$(bootloader)
    echo "This will:"
    echo "  • install ${B}snapper${N} + ${B}snap-pac${N} (a snapshot before and after every pacman run)"
    echo "  • keep the last ~10 snapshots, no hourly ones"
    case $bl in
        grub)   echo "  • install ${B}grub-btrfs${N} so snapshots show up in the boot menu" ;;
        limine) echo "  • install ${B}limine-snapper-sync${N} (AUR) so snapshots show up in the boot menu" ;;
        *)      echo "  • ${Y}$bl: snapshots won't be in the boot menu${N} (restore from a live USB if ever needed)" ;;
    esac
    [[ ${1:-} == -y ]] || { read -rp "Continue? [y/N] " a; [[ $a =~ ^[Yy] ]] || return 1; }

    sudo pacman -S --needed --noconfirm snapper snap-pac || return 1
    pacman -Qq snapper >/dev/null 2>&1 && record "pkg snapper"; record "pkg snap-pac"

    if ! has_config; then
        # archinstall often mounts an @.snapshots subvolume at /.snapshots, which makes create-config fail
        if mountpoint -q "$R/.snapshots" 2>/dev/null; then
            if [[ -n $(sudo ls -A "$R/.snapshots" 2>/dev/null) ]]; then
                echo "${RD}/.snapshots already holds snapshots from another tool.${N} Not touching it; set snapper up by hand (see README)."
                return 1
            fi
            echo "Re-using the existing @.snapshots subvolume…"
            sudo umount "$R/.snapshots" && sudo rmdir "$R/.snapshots" \
                && sudo snapper -c root create-config / \
                && sudo btrfs subvolume delete "$R/.snapshots" >/dev/null \
                && sudo mkdir "$R/.snapshots" && sudo mount -a && sudo chmod 750 "$R/.snapshots" || { echo "${RD}Could not prepare /.snapshots${N}"; return 1; }
        else
            sudo snapper -c root create-config / || return 1
        fi
        record "config root"
    fi
    # retention: numbered snapshots only (2 per update), cleanup on a timer
    sudo sed -i -E 's/^TIMELINE_CREATE=.*/TIMELINE_CREATE="no"/; s/^NUMBER_CLEANUP=.*/NUMBER_CLEANUP="yes"/;
                   s/^NUMBER_LIMIT=.*/NUMBER_LIMIT="10"/; s/^NUMBER_LIMIT_IMPORTANT=.*/NUMBER_LIMIT_IMPORTANT="5"/' "$R/etc/snapper/configs/root"
    sudo systemctl disable --now snapper-timeline.timer >/dev/null 2>&1
    sudo systemctl enable --now snapper-cleanup.timer >/dev/null 2>&1 && record "unit snapper-cleanup.timer"
    # plocate must not index every snapshot copy
    [[ -f $R/etc/updatedb.conf ]] && ! grep -q '\.snapshots' "$R/etc/updatedb.conf" \
        && sudo sed -i -E 's/^(PRUNENAMES = ")/\1.snapshots /' "$R/etc/updatedb.conf"

    case $bl in
        grub)
            sudo pacman -S --needed --noconfirm grub-btrfs inotify-tools && record "pkg grub-btrfs"
            sudo systemctl enable --now grub-btrfsd >/dev/null 2>&1 && record "unit grub-btrfsd"
            sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 ;;
        limine)
            local h; h=$(aur)
            if [[ -n $h ]]; then
                "$h" -S --needed --noconfirm limine-snapper-sync && record "pkg limine-snapper-sync"
                sudo systemctl enable --now limine-snapper-sync >/dev/null 2>&1 && record "unit limine-snapper-sync"
            else echo "${Y}No AUR helper: install limine-snapper-sync yourself to list snapshots in the boot menu.${N}"; fi ;;
    esac
    sudo snapper -c root create -c number -d "hyprisland: snapshots enabled" && echo "${G}✓ Snapshots are on.${N} The first one was just taken."
    notify "Snapshots on" "One is taken before every update" checkCircle ok
}

undo() {
    [[ -f $STATE ]] || { echo "Nothing to undo."; return 0; }
    echo "This removes what hyprisland set up for snapshots (existing snapshots stay on disk)."
    read -rp "Continue? [y/N] " a; [[ $a =~ ^[Yy] ]] || return 1
    tac "$STATE" | while read -r kind what; do
        case $kind in
            unit) sudo systemctl disable --now "$what" >/dev/null 2>&1 ;;
            pkg)  [[ $what == snapper ]] && continue; sudo pacman -Rns --noconfirm "$what" >/dev/null 2>&1 ;;
        esac
    done
    sudo rm -f "$STATE"
    echo "Done. The snapper config was kept so your snapshots stay usable (remove with: sudo snapper -c root delete-config)."
}

backup() {
    local dir="$HOME/hyprisland-recovery/$(date +%F)"
    mkdir -p "$dir"
    pacman -Qqen > "$dir/packages-repo.txt"
    pacman -Qqem > "$dir/packages-aur.txt"
    sudo tar --xattrs --acls -czf "$dir/etc.tar.gz" -C / etc 2>/dev/null && sudo chown "$USER:" "$dir/etc.tar.gz"
    cat > "$dir/RESTORE.txt" <<EOF
Reinstall the same packages after a fresh install:
  sudo pacman -S --needed - < packages-repo.txt
  yay -S --needed - < packages-aur.txt
System settings are in etc.tar.gz (extract only the files you need).
EOF
    echo "${G}✓ Recovery kit saved to $dir${N}"
    ls "$HOME/hyprisland-recovery" | head -n -5 | while read -r old; do rm -rf "$HOME/hyprisland-recovery/$old"; done   # keep 5
}

case ${1:-status} in
    status) status ;;
    setup)  setup "${2:-}" ;;
    create) sudo snapper -c root create -c number -d "${2:-manual}" && notify "Snapshot taken" "${2:-manual}" checkCircle ok ;;
    list)   sudo snapper -c root list ;;
    backup) backup ;;
    undo)   undo ;;
    *) sed -n '2,10p' "$0"; exit 1 ;;
esac
