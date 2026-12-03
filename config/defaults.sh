# Shared configuration for Noctalia Void build scripts.
# shellcheck shell=bash

PROJECT_NAME="Noctalia Void"
PROJECT_SLUG="noctalia-void"
GITHUB_REPO="${GITHUB_REPO:-felizine/Noctalia-Void}"

ARCH="${ARCH:-x86_64-musl}"
VOID_REPO="${VOID_REPO:-https://repo-default.voidlinux.org/current/musl}"
VOID_MUSL_IMAGE="${VOID_MUSL_IMAGE:-voidlinux/voidlinux-musl:latest}"
BUILDER_IMAGE="${BUILDER_IMAGE:-noctalia-void-builder:latest}"
MKLIVE_IMAGE="${MKLIVE_IMAGE:-ghcr.io/void-linux/void-mklive:20250116R1}"

# Packages installed in the live image and inherited by the installed system.
# Keep this list explicit: it is the definition of the Noctalia Void desktop.
DESKTOP_PACKAGES="
elogind dbus polkit
NetworkManager wpa_supplicant dhcpcd
bluez
pipewire wireplumber alsa-pipewire alsa-utils libspa-bluetooth
pulseaudio-utils pavucontrol
mesa-dri vulkan-loader mesa-vulkan-radeon mesa-vulkan-intel
linux-firmware-amd linux-firmware-intel linux-firmware-network linux-firmware-broadcom
xorg-server-xwayland
xdg-desktop-portal xdg-desktop-portal-umbriel xdg-desktop-portal-gtk
noctalia-shell umbriel luciole noctalia-greeter
kitty firefox
mousepad mpv zathura zathura-pdf-poppler imv
7zip xarchiver
gvfs gvfs-smb gvfs-mtp
ffmpeg poppler
shared-mime-info gsettings-desktop-schemas dconf
adwaita-icon-theme papirus-icon-theme hicolor-icon-theme
sound-theme-freedesktop
snapper
noto-fonts-ttf dejavu-fonts-ttf nerd-fonts-symbols-ttf font-hack-ttf
gnome-keyring udisks2
xdg-user-dirs xdg-user-dirs-gtk xdg-utils
qt6ct nwg-look arc-theme matugen
git curl wget unzip rsync nano htop
qemu-ga spice-vdagent
"

INSTALLER_PACKAGES="
calamares limine sudo qt6-wayland
rsync squashfs-tools
efibootmgr dosfstools mtools
kbd ckbcomp
dracut cryptsetup lvm2 mdadm btrfs-progs xfsprogs
chrony acpid
"

PACKAGES="${DESKTOP_PACKAGES} ${INSTALLER_PACKAGES}"

# Services enabled in the live image by mklive, and later in the installed
# system by the Calamares services-runit module.
SERVICES="dbus elogind NetworkManager polkitd bluetoothd greetd chronyd acpid qemu-ga"

# xbps-src templates built by this project.
PACKAGE_TEMPLATES="noctalia-shell umbriel luciole noctalia-greeter xdg-desktop-portal-umbriel calamares"
