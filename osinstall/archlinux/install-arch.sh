#!/bin/sh
set -eu

export LC_ALL=C

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

check_disk() {
    [ "$(lsblk -dnro TYPE -- "$disk")" = disk ] || fail 'Select a whole disk, such as /dev/sda.'
    [ "$(blockdev --getro "$disk")" = 0 ] || fail "$disk is read-only."

    devices=$(lsblk -nr -o MAJ:MIN -- "$disk")
    if printf '%s\n' "$devices" | grep -Fxq -- "$live_media"; then
        fail "$disk contains the running Arch installer."
    fi

    disk_layout=$(lsblk -nrpo NAME,TYPE,MOUNTPOINTS -- "$disk")
    if printf '%s\n' "$disk_layout" | awk 'NF > 2 || ($2 != "disk" && $2 != "part") { busy = 1 } END { exit !busy }'; then
        fail "$disk has mounted filesystems, active swap, or active storage mappings."
    fi
}

cleanup() {
    status=$?
    if mountpoint -q -- "$target"; then
        umount -R -- "$target" || status=1
    fi
    rmdir -- "$target" || status=1
    if [ "$status" -eq 0 ]; then
        printf '\nArch Linux is installed on %s. Reboot without the installer USB and log in as "user".\n' "$disk"
    fi
    exit "$status"
}

[ "$(id -u)" -eq 0 ] || fail 'Run this script as root from the Arch Linux installer.'
[ ! -d /sys/firmware/efi ] || fail 'Boot the Arch Linux installer in legacy BIOS mode.'
live_media=$(findmnt -nro MAJ:MIN --mountpoint /run/archiso/bootmnt) ||
    fail 'Boot from the Arch Linux installer with its installation media mounted.'
[ -t 0 ] || fail 'Run this script in a terminal. Use ssh -t for a remote session.'

lsblk -dpo NAME,SIZE,MODEL,TRAN,RO,TYPE
printf '\nWhole disk to erase and install to (e.g. /dev/sda): '
IFS= read -r device
case "$device" in
    /dev/*) ;;
    *) fail 'Enter a path under /dev/.' ;;
esac
disk=$(realpath -e -- "$device") || fail "Device $device does not exist."
[ -b "$disk" ] || fail "$device is not a block device."
check_disk
disk_seq=$(blockdev --getdiskseq "$disk")
disk_bytes=$(blockdev --getsize64 "$disk")
sector_bytes=$(blockdev --getss "$disk")
[ "$((disk_bytes / sector_bytes))" -le 4294967296 ] ||
    fail "$disk is too large for a single MBR partition spanning the disk."

printf 'Hostname [archlinux]: '
IFS= read -r hostname
hostname=${hostname:-archlinux}
case "$hostname" in
    -*|*-|*[!a-zA-Z0-9-]*) fail 'Use letters, digits, or interior hyphens for the hostname.' ;;
esac
[ "${#hostname}" -le 63 ] || fail 'The hostname must be at most 63 characters.'

printf 'Console keyboard layout [fr] (e.g. us or de-latin1): '
IFS= read -r keymap
keymap=${keymap:-fr}
localectl --no-pager list-keymaps | grep -Fxq -- "$keymap" ||
    fail "Unknown keyboard layout: $keymap. Run localectl list-keymaps to see available layouts."

printf 'Time zone [Europe/Paris] (e.g. UTC): '
IFS= read -r timezone
timezone=${timezone:-Europe/Paris}
case "$timezone" in
    /*|*..*|*[!a-zA-Z0-9_+/-]*) fail 'Enter a time zone such as UTC or Europe/Paris.' ;;
esac
zone_file=/usr/share/zoneinfo/$timezone
[ -f "$zone_file" ] && [ "$(head -c 4 -- "$zone_file")" = TZif ] || fail "Unknown time zone: $timezone"

printf '\n'
lsblk -po NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS -- "$disk"
printf '\nAll data on %s will be erased and replaced by one ext4 partition (BIOS/MBR).\n' "$disk"
printf 'Type ERASE %s to proceed: ' "$disk"
IFS= read -r confirmation
if [ "$confirmation" != "ERASE $disk" ]; then
    printf 'Cancelled.\n'
    exit 0
fi

exec 9>"/run/lock/archlinux-install.$disk_seq"
flock -n 9 || fail "An installation to $disk is already running."

# Check mirror access before overwriting the disk.
pacman -Sy --noconfirm
[ "$(blockdev --getdiskseq "$disk")" = "$disk_seq" ] || fail "$disk changed after selection."
check_disk

case "$(tty)" in
    /dev/tty[0-9]*) loadkeys -- "$keymap" ;;
esac

target=$(mktemp -d /mnt/arch-install.XXXXXX)
trap cleanup 0
trap 'exit 1' HUP INT TERM

# The 1 MiB gap before the partition leaves room for GRUB's BIOS core image.
sfdisk --lock=yes --wipe always --wipe-partitions always -- "$disk" <<'PARTITIONS'
label: dos
start=1MiB, type=83, bootable
PARTITIONS
udevadm settle

disk_layout=$(lsblk -nrpo NAME,TYPE -- "$disk")
partition=$(printf '%s\n' "$disk_layout" | awk '$2 == "part" { print $1 }')
[ -b "$partition" ] || fail "Could not identify the new partition on $disk."
mkfs.ext4 -L archroot "$partition"
mount -- "$partition" "$target"

set -- base linux linux-firmware e2fsprogs grub sudo openssh git wget curl networkmanager dnsmasq
cpu_vendor=$(awk '/^vendor_id[[:space:]]*:/ { print $3; exit }' /proc/cpuinfo)
case "$cpu_vendor" in
    GenuineIntel) set -- "$@" intel-ucode ;;
    AuthenticAMD) set -- "$@" amd-ucode ;;
esac
pacstrap -K "$target" "$@"
genfstab -U "$target" > "$target/etc/fstab"
[ -s "$target/etc/fstab" ] || fail 'Could not generate fstab.'

ln -sfn "$zone_file" "$target/etc/localtime"
printf 'KEYMAP=%s\n' "$keymap" > "$target/etc/vconsole.conf"
printf 'en_US.UTF-8 UTF-8\n' > "$target/etc/locale.gen"
printf 'LANG=en_US.UTF-8\n' > "$target/etc/locale.conf"
printf '%s\n' "$hostname" > "$target/etc/hostname"
arch-chroot "$target" locale-gen

cat > "$target/etc/ssh/sshd_config.d/10-installer.conf" <<'SSH_CONFIG'
PasswordAuthentication yes
PermitRootLogin no
SSH_CONFIG
systemctl --root="$target" enable NetworkManager.service sshd.service

arch-chroot "$target" passwd -l root
arch-chroot "$target" useradd -m -G wheel -s /bin/bash user
printf '\nSet the password for "user".\n'
arch-chroot "$target" passwd user

printf '%%wheel ALL=(ALL:ALL) ALL\n' > "$target/etc/sudoers.d/10-wheel"
chmod 0440 "$target/etc/sudoers.d/10-wheel"
arch-chroot "$target" visudo -c

arch-chroot "$target" grub-install --target=i386-pc --recheck "$disk"
arch-chroot "$target" grub-mkconfig -o /boot/grub/grub.cfg
sync
